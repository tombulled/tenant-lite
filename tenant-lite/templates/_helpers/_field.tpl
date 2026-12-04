{{- define "tenant.field" -}}
  {{- $_args := concat . (list nil nil nil) -}}
  {{- $name := index $_args 0 -}}
  {{- $value := index $_args 1 -}}
  {{- $indent := index $_args 2 | default 0 -}}

  {{- if ne $value nil -}}
    {{- (dict $name $value) | toYaml | nindent $indent -}}
  {{- end -}}
{{- end -}}

{{- define "tenant.field.list" -}}
  {{- $_args := concat . (list nil nil nil) -}}
  {{- $name := index $_args 0 -}}
  {{- $value := index $_args 1 -}}
  {{- $indent := index $_args 2 | default 0 -}}

  {{- if kindIs "map" $value -}}
    {{- $list := list -}}

    {{- range $key, $val := $value -}}
      {{- if eq $val nil -}}
        {{- continue -}}
      {{- end -}}

      {{- if eq .enabled false -}}
        {{- continue -}}
      {{- end -}}

      {{- $_ := unset . "enabled" -}}

      {{- $list = append $list . -}}
    {{- end -}}

    {{- $value = $list -}}
  {{- end -}}
 
  {{- include "tenant.field" (list $name $value $indent) -}}
{{- end -}}
