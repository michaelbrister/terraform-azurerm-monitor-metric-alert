# Azure Monitor metric alert

Creates one static, dynamic or Application Insights availability rule. For availability, scope the rule to the web test and component and supply web_test_criteria alone. Each criterion accepts a namespace, metric name, aggregation, operator, numeric threshold and optional dimension filters. Azure evaluates multiple criteria together. Use separate rules for independent conditions.

## Example

```hcl
module "cpu_alert" {
  source              = "../../terraform-azurerm-monitor-metric-alert"
  workload            = "orders"
  environment         = "prod"
  resource_group_name = "rg-orders-prod"
  rule_name           = "high-cpu"
  scopes              = [module.container_app.id]
  action_group_ids    = [module.on_call.id]
  criteria = [{
    metric_namespace = "Microsoft.App/containerApps"
    metric_name      = "CpuPercentage"
    aggregation      = "Average"
    operator         = "GreaterThanOrEqual"
    threshold        = 80
  }]
}
```

The example assumes a Container App and an action group exposing their IDs. Default severity is 2. The rule checks a five-minute window every minute and resolves automatically. Set `frequency` and `window_size` using ISO 8601 durations. For multiple resources or group and subscription scopes, supply `target_resource_type` and `target_resource_location`. Use `dimensions = { podName = { values = ["*"] } }` inside a criterion to split a supported metric by pod. An empty action list delivers no notifications.

## Dynamic thresholds

Omit `criteria` and supply one `dynamic_criteria` object for adaptive evaluation. For example, inside the module call use

```hcl
dynamic_criteria = {
  metric_namespace         = "Microsoft.App/containerApps"
  metric_name              = "Requests"
  aggregation              = "Total"
  operator                 = "GreaterOrLessThan"
  alert_sensitivity        = "Medium"
  evaluation_total_count   = 4
  evaluation_failure_count = 2
}
```

Use `severity_alias` to override numeric severity with critical, error, warning, informational or verbose. Set `webhook_properties` to attach routing metadata and `runbook_url` to add an HTTPS remediation link to each action. The explicit link takes precedence over a same-named property. Set `enable_default_tags = false` to send only caller tags. Additional outputs are `severity`, `scopes` and the static `thresholds` list.

## Module behavior

Requires Terraform 1.9+ and AzureRM ~> 4.81. The caller configures the provider. Optional `location_short` and `instance` contribute to the generated name. Set `name_override` to supply an explicit name. Caller tags take precedence over default workload, environment and management tags. Setting `enabled = false` retains the resource. Outputs are `id` and `name`.

## Tests

Run from this directory with Go 1.26+.

```sh
terraform fmt -check -recursive
(cd test && go test -count=1 ./...)
(cd test && TERRATEST_OFFLINE=true go test -count=1 ./...)
```

The full suite validates Terraform and runs mocked provider plans in temporary directories. Offline mode runs provider-free input tests. Neither suite provisions resources.

## Module checks

Run `make docs` after changing the interface. Run `make check` for formatting, validation, TFLint, mocked tests, documentation drift and a Trivy configuration scan. Run `make test-integration` for the provider-backed mock suite. See the CI workflow for tool versions and sibling repositories required alongside this checkout.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | ~> 4.81 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | ~> 4.81 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_monitor_metric_alert.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_metric_alert) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_action_group_ids"></a> [action\_group\_ids](#input\_action\_group\_ids) | Action group resource IDs notified by this rule. | `list(string)` | `[]` | no |
| <a name="input_auto_mitigate"></a> [auto\_mitigate](#input\_auto\_mitigate) | Resolve the alert when its condition clears. | `bool` | `true` | no |
| <a name="input_criteria"></a> [criteria](#input\_criteria) | Static threshold conditions. All conditions must be met for the alert to fire. | <pre>list(object({<br/>    metric_namespace       = string<br/>    metric_name            = string<br/>    aggregation            = string<br/>    operator               = string<br/>    threshold              = number<br/>    skip_metric_validation = optional(bool, false)<br/>    dimensions = optional(map(object({<br/>      operator = optional(string, "Include")<br/>      values   = list(string)<br/>    })), {})<br/>  }))</pre> | `[]` | no |
| <a name="input_description"></a> [description](#input\_description) | Explanation included with the alert. | `string` | `null` | no |
| <a name="input_dynamic_criteria"></a> [dynamic\_criteria](#input\_dynamic\_criteria) | One adaptive threshold. Omit static criteria when using it. | <pre>object({<br/>    metric_namespace         = string<br/>    metric_name              = string<br/>    operator                 = string<br/>    aggregation              = string<br/>    alert_sensitivity        = optional(string, "Medium")<br/>    evaluation_total_count   = optional(number, 4)<br/>    evaluation_failure_count = optional(number, 4)<br/>    ignore_data_before       = optional(string)<br/>    skip_metric_validation   = optional(bool, false)<br/>    dimensions               = optional(map(object({ operator = optional(string, "Include"), values = list(string) })), {})<br/>  })</pre> | `null` | no |
| <a name="input_enable_default_tags"></a> [enable\_default\_tags](#input\_enable\_default\_tags) | Include workload, environment and management tags. | `bool` | `true` | no |
| <a name="input_enabled"></a> [enabled](#input\_enabled) | Enable the resource without changing its Terraform address. | `bool` | `true` | no |
| <a name="input_environment"></a> [environment](#input\_environment) | Environment identifier used in CAF naming and default tags (e.g., dev, test, stg, prod). | `string` | n/a | yes |
| <a name="input_frequency"></a> [frequency](#input\_frequency) | ISO 8601 evaluation interval. | `string` | `"PT1M"` | no |
| <a name="input_instance"></a> [instance](#input\_instance) | Optional instance suffix for CAF naming when deploying multiple instances (e.g., 001, 01). | `string` | `null` | no |
| <a name="input_location_short"></a> [location\_short](#input\_location\_short) | Optional short Azure region code for CAF naming (e.g., eus, eus2, wus2, weu, neu, uks, cac). Omit to keep names shorter. | `string` | `null` | no |
| <a name="input_name_override"></a> [name\_override](#input\_name\_override) | Explicit resource name in place of the generated name. | `string` | `null` | no |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Resource group that owns this Azure Monitor resource. | `string` | n/a | yes |
| <a name="input_rule_name"></a> [rule\_name](#input\_rule\_name) | Unique rule suffix such as high-cpu. | `string` | n/a | yes |
| <a name="input_runbook_url"></a> [runbook\_url](#input\_runbook\_url) | Optional HTTPS remediation guide attached as the runbook\_url action property. | `string` | `null` | no |
| <a name="input_scopes"></a> [scopes](#input\_scopes) | Azure resource IDs to monitor. | `set(string)` | n/a | yes |
| <a name="input_severity"></a> [severity](#input\_severity) | Azure severity from 0 (critical) to 4 (verbose). | `number` | `2` | no |
| <a name="input_severity_alias"></a> [severity\_alias](#input\_severity\_alias) | Optional named severity overriding severity. | `string` | `null` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags merged over the workload, environment and Terraform defaults. | `map(string)` | `{}` | no |
| <a name="input_target_resource_location"></a> [target\_resource\_location](#input\_target\_resource\_location) | Target region for multi-resource, resource group or subscription scopes. | `string` | `null` | no |
| <a name="input_target_resource_type"></a> [target\_resource\_type](#input\_target\_resource\_type) | Resource type for multi-resource, resource group or subscription scopes. | `string` | `null` | no |
| <a name="input_web_test_criteria"></a> [web\_test\_criteria](#input\_web\_test\_criteria) | Availability criterion for an Application Insights component and standard web test. | `object({ component_id = string, web_test_id = string, failed_location_count = number })` | `null` | no |
| <a name="input_webhook_properties"></a> [webhook\_properties](#input\_webhook\_properties) | Additional properties for every action. | `map(string)` | `{}` | no |
| <a name="input_window_size"></a> [window\_size](#input\_window\_size) | ISO 8601 aggregation period, at least as long as frequency. | `string` | `"PT5M"` | no |
| <a name="input_workload"></a> [workload](#input\_workload) | Short workload or application name used in CAF naming (alert-<workload>-<environment>[-region][-instance]). | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_id"></a> [id](#output\_id) | Azure Monitor metric alert id. |
| <a name="output_name"></a> [name](#output\_name) | Azure Monitor metric alert name. |
| <a name="output_scopes"></a> [scopes](#output\_scopes) | Scopes. |
| <a name="output_severity"></a> [severity](#output\_severity) | Severity. |
| <a name="output_thresholds"></a> [thresholds](#output\_thresholds) | Thresholds. |
<!-- END_TF_DOCS -->