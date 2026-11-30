{{/*
Expand the name of the chart.
*/}}
{{- define "daily-news.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "daily-news.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "daily-news.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "daily-news.labels" -}}
helm.sh/chart: {{ include "daily-news.chart" . }}
{{ include "daily-news.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "daily-news.selectorLabels" -}}
app.kubernetes.io/name: {{ include "daily-news.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "daily-news.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "daily-news.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Shared pod spec pieces for the Deployment and the CronJob
*/}}
{{- define "daily-news.image" -}}
"{{ .Values.image.repository }}:{{ .Values.image.tag | default .Chart.AppVersion }}"
{{- end }}

{{- define "daily-news.envFrom" -}}
{{- if or .Values.configMap.enabled .Values.existingSecret }}
envFrom:
  {{- if .Values.configMap.enabled }}
  - configMapRef:
      name: {{ include "daily-news.fullname" . }}-config
  {{- end }}
  {{- if .Values.existingSecret }}
  - secretRef:
      name: {{ .Values.existingSecret }}
  {{- end }}
{{- end }}
{{- end }}

{{/*
hostPath directories are created as root: chown them to the app user before starting
*/}}
{{- define "daily-news.initContainers" -}}
initContainers:
  - name: fix-permissions
    image: {{ include "daily-news.image" . }}
    imagePullPolicy: {{ .Values.image.pullPolicy }}
    command: ["chown", "-R", "{{ .Values.podSecurityContext.runAsUser }}:{{ .Values.podSecurityContext.runAsGroup }}", "/data"]
    securityContext:
      runAsUser: 0
      runAsNonRoot: false
      capabilities:
        drop: ["ALL"]
        add: ["CHOWN", "FOWNER"]
    volumeMounts:
      - name: data
        mountPath: /data
{{- end }}

{{- define "daily-news.podExtras" -}}
volumes:
  - name: data
    hostPath:
      path: {{ .Values.persistence.hostPath }}
      type: DirectoryOrCreate
{{- with .Values.nodeSelector }}
nodeSelector:
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- with .Values.affinity }}
affinity:
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- with .Values.tolerations }}
tolerations:
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- end }}
