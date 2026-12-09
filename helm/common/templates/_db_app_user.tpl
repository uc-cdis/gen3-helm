{{/*
  A second database role for the service, beside the <chart>-dbcreds role. The dbcreds role owns
  the tables and runs migrations, and an owner can switch row level security off on its own
  tables, so a service relying on row level security connects as this role instead, which owns
  nothing. Opt-in per chart with postgres.appUser.enabled.

  common.db_setup_job creates the role if it is missing, using the admin connection it already
  has; like <chart>-dbcreds, the password is set only at creation. Its credentials follow the
  same local/External Secrets split as <chart>-dbcreds. Table privileges are the chart's business: they can only be granted once the
  migrations have created the tables.
*/}}

{{/*
  Resolved settings, so every template agrees on names.
*/}}
{{- define "common.db_app_user.settings" -}}
{{- $appUser := dig "appUser" dict (.Values.postgres | default dict) -}}
{{- $owner := dig "username" "" (.Values.postgres | default dict) | default (printf "%s_%s" .Chart.Name .Release.Name) -}}
enabled: {{ dig "enabled" false $appUser }}
generateSecret: {{ dig "generateSecret" false $appUser }}
readOnly: {{ dig "readOnly" false $appUser }}
username: {{ dig "username" "" $appUser | default (printf "%s_app" $owner) | quote }}
secretName: {{ printf "%s-app-dbcreds" .Chart.Name | quote }}
{{- end }}

{{/*
  Secrets Manager name of the app role's credentials.
*/}}
{{- define "common.externalSecret.appDbcreds.name" -}}
{{- if .Values.externalSecrets.appDbcreds }}
  {{- .Values.externalSecrets.appDbcreds }}
{{- else }}
  {{- .Values.global.environment }}- {{- .Chart.Name }}-app-creds
{{- end -}}
{{- end -}}

{{/*
  The app role's password: the one already in the Secret if there is one, a new random one
  otherwise. Same approach as gen3.service-postgres for <chart>-dbcreds.
*/}}
{{- define "common.db_app_user.password" -}}
{{- $settings := include "common.db_app_user.settings" . | fromYaml -}}
{{- $existing := (lookup "v1" "Secret" .Release.Namespace $settings.secretName).data | default dict -}}
{{- if hasKey $existing "password" }}
{{- index $existing "password" | b64dec }}
{{- else }}
{{- randAlphaNum 20 }}
{{- end }}
{{- end }}

{{/*
  Local Secret with the app role's credentials, rendered when <chart>-dbcreds is rendered locally.
*/}}
{{- define "common.db-app-secret" -}}
{{- $settings := include "common.db_app_user.settings" . | fromYaml -}}
{{- if and $settings.enabled (not $settings.generateSecret) (or (not .Values.global.externalSecrets.deploy) .Values.global.externalSecrets.createLocalK8sSecret) }}
apiVersion: v1
kind: Secret
metadata:
  name: {{ $settings.secretName }}
data:
  username: {{ $settings.username | b64enc | quote }}
  password: {{ include "common.db_app_user.password" . | b64enc | quote }}
{{- end }}
{{- end }}

{{/*
  ExternalSecret for the app role's credentials, mirroring common.externalSecret.db.
*/}}
{{- define "common.externalSecret.appDb" -}}
{{- $settings := include "common.db_app_user.settings" . | fromYaml -}}
{{- if and $settings.enabled (not $settings.generateSecret) .Values.global.externalSecrets.deploy (not .Values.global.externalSecrets.createLocalK8sSecret) }}
apiVersion: {{ include "common.externalSecrets.apiVersion" . }}
kind: ExternalSecret
metadata:
  name: {{ $settings.secretName }}
spec:
  refreshInterval: 5m
  secretStoreRef:
    name: {{ include "common.SecretStore" . }}
    kind: SecretStore
  target:
    name: {{ $settings.secretName }}
    creationPolicy: Owner
  dataFrom:
  - extract:
      key: {{ include "common.externalSecret.appDbcreds.name" . }}
      conversionStrategy: Default
      decodingStrategy: None
{{- end }}
{{- end -}}

{{/*
  Bootstrap Secret seeding the app role's Secrets Manager entry, mirroring
  common.secret.db.bootstrap. Only the first push lands: the PushSecret is IfNotExists.
*/}}
{{- define "common.secret.appDb.bootstrap" -}}
{{- $settings := include "common.db_app_user.settings" . | fromYaml -}}
{{- if and $settings.enabled (not $settings.generateSecret) .Values.global.externalSecrets.deploy (or .Values.global.externalSecrets.pushSecret .Values.externalSecrets.pushSecret) }}
apiVersion: v1
kind: Secret
metadata:
  name: {{ $settings.secretName }}-bootstrap
  labels:
    app.kubernetes.io/name: {{ .Chart.Name }}
type: Opaque
data:
  username: {{ $settings.username | b64enc | quote }}
  password: {{ include "common.db_app_user.password" . | b64enc | quote }}
{{- end }}
{{- end -}}

{{/*
  PushSecret for the bootstrap above. Applied by common.db_setup_job, like common.db-push-secret.
*/}}
{{- define "common.app-db-push-secret" -}}
{{- $settings := include "common.db_app_user.settings" . | fromYaml -}}
apiVersion: external-secrets.io/v1alpha1
kind: PushSecret
metadata:
  name: {{ $settings.secretName }}
spec:
  updatePolicy: IfNotExists
  refreshInterval: 2m
  secretStoreRefs:
    {{- if ne .Values.global.externalSecrets.clusterSecretStoreRef "" }}
    - name: {{ .Values.global.externalSecrets.clusterSecretStoreRef }}
      kind: ClusterSecretStore
    {{- else }}
    - name: {{ include "common.SecretStore" . }}
      kind: SecretStore
    {{- end }}
  selector:
    secret:
      name: {{ $settings.secretName }}-bootstrap
  data:
    - match:
        remoteRef:
          remoteKey: {{ include "common.externalSecret.appDbcreds.name" . }}
{{- end -}}

{{/*
  The part of common.db_setup_job's script that creates the app role. Runs on every run, whether
  or not the database already existed, as the admin connection set up there. Emitted at column 0;
  the caller nindents it.
*/}}
{{- define "common.db_app_user.setup" -}}
{{- $settings := include "common.db_app_user.settings" . | fromYaml -}}
{{- $secret := $settings.secretName -}}
{{- if $settings.generateSecret }}
# generateSecret: this Job owns the Secret (never rendered by Helm, so Argo/Helm cannot rotate it).
# Created once with a random password; the role password is re-synced to it on every run.
if ! kubectl -n {{ .Release.Namespace }} get secret {{ $secret }} >/dev/null 2>&1; then
  echo "Creating secret {{ $secret }} ..."
  APP_NEW_PASSWORD="$(LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32)"
  if [ "${#APP_NEW_PASSWORD}" -ne 32 ]; then
    echo "ERROR: could not generate a password for {{ $secret }}"
    exit 1
  fi
  kubectl -n {{ .Release.Namespace }} create secret generic {{ $secret }} \
    --from-literal=username={{ $settings.username }} \
    --from-literal=password="$APP_NEW_PASSWORD"
  unset APP_NEW_PASSWORD
fi
{{- else if and .Values.global.externalSecrets.deploy (or .Values.global.externalSecrets.pushSecret .Values.externalSecrets.pushSecret) }}
echo "Creating PushSecret {{ $secret }} ..."
echo '{{ include "common.app-db-push-secret" . | b64enc }}' | base64 --decode | kubectl -n {{ .Release.Namespace }} apply -f -
kubectl -n {{ .Release.Namespace }} wait --for=condition=Ready pushsecret/{{ $secret }} --timeout=300s
{{- end }}
# Read at run time rather than mounted: with External Secrets the Secret exists only once the
# remote entry does, and mounting it would keep this Job from starting at all.
echo "Waiting for secret {{ $secret }} ..."
for i in $(seq 1 60); do
  kubectl -n {{ .Release.Namespace }} get secret {{ $secret }} >/dev/null 2>&1 && break
  sleep 5
done
APP_PGUSER="$(kubectl -n {{ .Release.Namespace }} get secret {{ $secret }} -o jsonpath='{.data.username}' | base64 -d)"
APP_PGPASSWORD="$(kubectl -n {{ .Release.Namespace }} get secret {{ $secret }} -o jsonpath='{.data.password}' | base64 -d)"
if [ -z "$APP_PGUSER" ] || [ -z "$APP_PGPASSWORD" ]; then
  echo "ERROR: {{ $secret }} has no username or password"
  exit 1
fi
# The password is set only when the role is created
echo "Creating app role $APP_PGUSER if missing ..."
psql -X -v ON_ERROR_STOP=1 -d "$SERVICE_PGDB" \
  -v app_user="$APP_PGUSER" -v app_password="$APP_PGPASSWORD" -v owner_user="$SERVICE_PGUSER" <<'SQL'
SELECT format(
    'DO $$ BEGIN RAISE EXCEPTION ''%%'', %L; END $$',
    format('The app role (%s) must differ from the admin and table owner roles.', :'app_user')
)
WHERE :'app_user' IN (current_user, :'owner_user') \gexec
SELECT format(
    'DO $$ BEGIN RAISE EXCEPTION ''%%'', %L; END $$',
    format('Role %s exists and is SUPERUSER or BYPASSRLS; the app role must be neither.', :'app_user')
)
FROM pg_roles WHERE rolname = :'app_user' AND (rolsuper OR rolbypassrls) \gexec
SELECT NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = :'app_user') AS create_app_role \gset
\if :create_app_role
CREATE ROLE :"app_user" LOGIN PASSWORD :'app_password' NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS;
\endif
SELECT format('GRANT CONNECT ON DATABASE %I TO %I', current_database(), :'app_user') \gexec
SQL
{{- if $settings.generateSecret }}
psql -X -q -v ON_ERROR_STOP=1 -d "$SERVICE_PGDB" -v app_user="$APP_PGUSER" -v app_password="$APP_PGPASSWORD" <<'SQL'
ALTER ROLE :"app_user" WITH LOGIN PASSWORD :'app_password';
SQL
echo "Synced password of $APP_PGUSER to {{ $secret }}"
{{- end }}
{{- if $settings.readOnly }}
# readOnly: SELECT on everything the table owner has and will create (e.g. tables created later by
# migrations). Run as the owner, so no admin membership in the owner role is needed.
echo "Granting read-only access on $SERVICE_PGUSER's schemas to $APP_PGUSER ..."
PGPASSWORD="$SERVICE_PGPASS" psql -X -v ON_ERROR_STOP=1 -h "$PGHOST" -p "$PGPORT" -U "$SERVICE_PGUSER" -d "$SERVICE_PGDB" \
  -v app_user="$APP_PGUSER" <<'SQL'
ALTER DEFAULT PRIVILEGES GRANT USAGE ON SCHEMAS TO :"app_user";
ALTER DEFAULT PRIVILEGES GRANT SELECT ON TABLES TO :"app_user";
ALTER DEFAULT PRIVILEGES GRANT SELECT ON SEQUENCES TO :"app_user";
SELECT format('GRANT USAGE ON SCHEMA %I TO %I', nspname, :'app_user'),
       format('GRANT SELECT ON ALL TABLES IN SCHEMA %I TO %I', nspname, :'app_user'),
       format('GRANT SELECT ON ALL SEQUENCES IN SCHEMA %I TO %I', nspname, :'app_user')
FROM pg_namespace WHERE pg_get_userbyid(nspowner) = current_user \gexec
SQL
{{- end }}
{{- end }}
