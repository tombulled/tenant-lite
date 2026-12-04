{{- define "tenant.data" -}}
  {{- /* Extract arguments */ -}}
  {{- $ := .root }}
  {{- $id := .id }}
  {{- $data := .data }}
  {{- $defaults := .defaults | default dict }}
  {{- $templateExclude := .templateExclude | default list -}}

  {{- /* If the resource data is nil, disable the resource */ -}}
  {{- if eq $data nil -}}
    {{- $data = dict "enabled" false -}}
  {{- end }}

  {{- /* Apply defaults */ -}}
  {{- $data = mustMergeOverwrite (deepCopy $defaults) (deepCopy $data) }}

  {{- /* Propagate the resource ID so it can be used during self-templating */ -}}
  {{- $_ := set $data "id" $id }}

  {{- if ne $data.enabled false }}
    {{- /* Default the resource's name to its ID if a name isn't specified */ -}}
    {{- if eq $data.name nil }}
      {{- $_ := set $data "name" $id }}
    {{- end }}

    {{- /* Temporarily remove any fields that should be excluded from templating */ -}}
    {{- $templateExcluded := dict -}}
    {{- range $key := $templateExclude -}}
      {{- if hasKey $data $key -}}
        {{- $_ := set $templateExcluded $key (index $data $key) -}}
        {{- $_ := unset $data $key -}}
      {{- end -}}
    {{- end -}}

    {{- /* Template the resource's name first */ -}}
    {{- $_ := set $data "name" (include "common.tplvalues.render" (dict "value" $data.name "context" $ "scope" $data)) }}

    {{- /* Template the resource's data using itself */ -}}
    {{- $data = include "common.tplvalues.render" (dict "value" $data "context" $ "scope" $data) | fromYaml }}

    {{- /* Re-add any fields that were excluded from templating */ -}}
    {{- $data = mustMergeOverwrite (deepCopy $data) (deepCopy $templateExcluded) }}

    {{- $data | toYaml }}
  {{- end }}
{{- end -}}

{{- define "tenant.datas" -}}
  {{- /* Extract arguments */ -}}
  {{- $ := .root }}
  {{- $valuesKey := .valuesKey }}
  {{- $defaultsKey := .defaultsKey }}
  {{- $defaults := .defaults }}
  {{- $templateExclude := .templateExclude -}}
  {{- $context := ternary .context $.Values (ne .context nil) }}

  {{- $values := index $context $valuesKey | default dict }}

  {{- /* Merge defaults */ -}}
  {{- $defaults = mustMergeOverwrite
    (deepCopy ($defaults | default dict))
    (deepCopy ($context.defaults | default dict))
    (deepCopy (index $context $defaultsKey | default dict))
  }}

  {{- $datas := list }}

  {{- range $id, $data := $values }}
    {{- with include "tenant.data" (dict
      "root" $
      "id" $id
      "data" $data
      "defaults" $defaults
      "templateExclude" $templateExclude
    ) | fromYaml }}
      {{- $datas = append $datas . }}
    {{- end }}
  {{- end }}

  {{- $datas | toYaml }}
{{- end -}}

{{- define "tenant.datas-with-namespaced" -}}
  {{- /* Extract arguments */ -}}
  {{- $ := .root -}}
  {{- $valuesKey := .valuesKey }}
  {{- $defaultsKey := .defaultsKey }}

  {{- /* Build a list of enabled top-level resource datas */ -}}
  {{- $resources := include "tenant.datas" (dict
    "root" $
    "valuesKey" $valuesKey
    "defaultsKey" $defaultsKey
  ) | fromYamlArray -}}

  {{- /* Build a list of enabled namespace resource datas */ -}}
  {{- $namespaces := include "tenant.namespaces" $ | fromYamlArray -}}

  {{- /* For each namespace, also build any namespace-specific resource datas, and append those to the list */ -}}
  {{- range $namespace := $namespaces -}}
    {{- /* Build defaults */ -}}
    {{- $namespacedDefaults := mustMergeOverwrite
      (deepCopy ($.Values.defaults | default dict))
      (deepCopy (index $.Values $defaultsKey | default dict))
      (dict "namespace" $namespace.name)
    }}

    {{- /* Build a list of enabled namespace-specific resource datas */ -}}
    {{- $namespacedResources := include "tenant.datas" (dict
      "root" $
      "valuesKey" $valuesKey
      "defaultsKey" $defaultsKey
      "defaults" $namespacedDefaults
      "context" ($namespace.resources | default dict)
    ) | fromYamlArray -}}

    {{- /* Add all of the namespace-specific resource datas to the list of resources */ -}}
    {{- $resources = concat $resources $namespacedResources -}}
  {{- end -}}

  {{- /* Finally, output the full set of resource datas as a YAML array */ -}}
  {{- $resources | toYaml -}}
{{- end -}}
