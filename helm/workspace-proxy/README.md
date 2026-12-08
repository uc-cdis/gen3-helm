# workspace-proxy

![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: 1.0](https://img.shields.io/badge/AppVersion-1.0-informational?style=flat-square)

Per-user workspace HTTP/WebSocket router for gen3 vectis. Replaces Emissary/Ambassador. Reads Service annotations written by Hatchery to resolve each user's workspace upstream, then proxies traffic from revproxy.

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
| blockedPathPrefixes | list | `[]` | Request path prefixes the proxy answers with 403 instead of forwarding to the user's workspace. Matched by whole path segment after resolving "..", so "/nbconvert" blocks /nbconvert/html/x.ipynb but not /nbconvertish. Disabling the notebook-extension:export plugin only hides the Export menu; the server-side /nbconvert/ endpoint that returns the file stays reachable until blocked here. Default is none. To block notebook export downloads set:   - "/nbconvert" |
| deploymentNamespace | string | `""` |  |
| disabledExtensions | list | `[]` | JupyterLab plugin ids to disable in every JupyterLab page (/lab, /doc) served to a browser, which hides the matching UI. The proxy adds them to the page config's disabledExtensions, since page loads through /api/workspace-assets/remote/lab no longer pass through the frontend. Default is none. To hide the download, notebook export and Workspaces UI set:   - "@jupyterlab/docmanager-extension:download"   - "@jupyterlab/filebrowser-extension:download"   - "@jupyterlab/notebook-extension:export"   - "@jupyterlab/workspaces-extension:menu"   - "@jupyterlab/workspaces-extension:commands" |
| image.pullPolicy | string | `"Always"` |  |
| image.repository | string | `"quay.io/cdis/gen3-vectis"` |  |
| image.tag | string | `"main"` |  |
| jegKernelSpecPolicy | string | `""` |  |
| kubernetesApiServerCIDRs | list | `[]` |  |
| listenAddr | string | `":8080"` |  |
| networkPolicy.enabled | bool | `true` |  |
| replicaCount | int | `2` |  |
| resources.limits.cpu | string | `"500m"` |  |
| resources.limits.memory | string | `"256Mi"` |  |
| resources.requests.cpu | string | `"50m"` |  |
| resources.requests.memory | string | `"64Mi"` |  |
| workspaceNamespace | string | `""` |  |
