# gen3-fhir-proxy

![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: main](https://img.shields.io/badge/AppVersion-main-informational?style=flat-square)

A Helm chart for gen3 FHIR proxy Service

Published versions of this chart are listed in the
[Helm repository](https://helm.gen3.org) (`helm search repo gen3`) and on the
[releases page](https://github.com/uc-cdis/gen3-helm/releases).

## Requirements

| Repository | Name |
|------------|------|
| file://../common | common |

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| affinity.podAntiAffinity.preferredDuringSchedulingIgnoredDuringExecution[0].podAffinityTerm.labelSelector.matchExpressions[0].key | string | `"app"` |  |
| affinity.podAntiAffinity.preferredDuringSchedulingIgnoredDuringExecution[0].podAffinityTerm.labelSelector.matchExpressions[0].operator | string | `"In"` |  |
| affinity.podAntiAffinity.preferredDuringSchedulingIgnoredDuringExecution[0].podAffinityTerm.labelSelector.matchExpressions[0].values[0] | string | `"gen3-fhir-proxy"` |  |
| affinity.podAntiAffinity.preferredDuringSchedulingIgnoredDuringExecution[0].podAffinityTerm.topologyKey | string | `"kubernetes.io/hostname"` |  |
| affinity.podAntiAffinity.preferredDuringSchedulingIgnoredDuringExecution[0].weight | int | `100` |  |
| autoscaling | object | `{}` |  |
| commonLabels.app | string | `"gen3-fhir-proxy"` |  |
| config.arboristUrl | string | `"http://arborist-service"` |  |
| config.debug | bool | `false` |  |
| config.enableOpenTelemetryTraces | bool | `false` |  |
| config.enablePrometheusMetrics | bool | `true` |  |
| config.fhirBackendAwsRegion | string | `""` |  |
| config.fhirBackendType | string | `""` |  |
| config.fhirServerUrl | string | `""` |  |
| config.gen3FhirProxyBaseUrl | string | `""` |  |
| config.isUpstreamCallerTrustedReverseProxy | bool | `true` |  |
| config.otelExporterOtlpEndpoint | string | `"http://alloy.monitoring:4318"` |  |
| config.prometheusMultiprocDir | string | `"/var/tmp/prometheus_metrics"` |  |
| config.urlPrefix | string | `"/fhir"` |  |
| criticalService | string | `"false"` |  |
| externalSecrets.fhirCreds | string | `""` |  |
| global.autoscaling.averageCPUValue | string | `"500m"` |  |
| global.autoscaling.averageMemoryValue | string | `"500Mi"` |  |
| global.autoscaling.enabled | bool | `false` |  |
| global.autoscaling.maxReplicas | int | `3` |  |
| global.autoscaling.minReplicas | int | `1` |  |
| global.environment | string | `"default"` |  |
| global.externalSecrets.deploy | bool | `false` |  |
| global.externalSecrets.separateSecretStore | bool | `false` |  |
| global.hostname | string | `"localhost"` |  |
| global.minAvailable | int | `1` |  |
| global.pdb | bool | `false` |  |
| global.topologySpread.enabled | bool | `false` |  |
| global.topologySpread.maxSkew | int | `1` |  |
| global.topologySpread.topologyKey | string | `"topology.kubernetes.io/zone"` |  |
| image.pullPolicy | string | `"IfNotPresent"` |  |
| image.repository | string | `"quay.io/cdis/gen3-fhir-proxy"` |  |
| image.tag | string | `""` |  |
| metricsEnabled | bool | `true` |  |
| partOf | string | `"backend"` |  |
| podAnnotations | object | `{}` |  |
| release | string | `"dev"` |  |
| replicaCount | int | `1` |  |
| resources.limits.memory | string | `"512Mi"` |  |
| resources.requests.cpu | string | `"100m"` |  |
| resources.requests.memory | string | `"256Mi"` |  |
| revisionHistoryLimit | int | `2` |  |
| selectorLabels.app | string | `"gen3-fhir-proxy"` |  |
| service.port | int | `80` |  |
| service.targetPort | int | `8000` |  |
| service.type | string | `"ClusterIP"` |  |
| serviceAccount.annotations | object | `{}` |  |
| serviceAccount.create | bool | `false` |  |
| serviceAccount.name | string | `""` |  |
| strategy.rollingUpdate.maxSurge | int | `1` |  |
| strategy.rollingUpdate.maxUnavailable | int | `0` |  |
| strategy.type | string | `"RollingUpdate"` |  |
| volumeMounts[0].mountPath | string | `"/var/tmp/prometheus_metrics"` |  |
| volumeMounts[0].name | string | `"prometheus-multiproc"` |  |
| volumes[0].emptyDir | object | `{}` |  |
| volumes[0].name | string | `"prometheus-multiproc"` |  |
