resource "azurerm_monitor_metric_alert" "this" {
  name                     = local.name
  resource_group_name      = var.resource_group_name
  enabled                  = var.enabled
  tags                     = local.tags
  description              = var.description
  scopes                   = var.scopes
  severity                 = var.severity_alias == null ? var.severity : local.severities[lower(var.severity_alias)]
  frequency                = var.frequency
  window_size              = var.window_size
  auto_mitigate            = var.auto_mitigate
  target_resource_type     = var.target_resource_type
  target_resource_location = var.target_resource_location

  dynamic "application_insights_web_test_location_availability_criteria" {
    for_each = var.web_test_criteria[*]
    iterator = availability
    content {
      component_id          = availability.value.component_id
      web_test_id           = availability.value.web_test_id
      failed_location_count = availability.value.failed_location_count
    }
  }

  dynamic "criteria" {
    for_each = var.criteria
    content {
      metric_namespace       = criteria.value.metric_namespace
      metric_name            = criteria.value.metric_name
      aggregation            = criteria.value.aggregation
      operator               = criteria.value.operator
      threshold              = criteria.value.threshold
      skip_metric_validation = criteria.value.skip_metric_validation
      dynamic "dimension" {
        for_each = criteria.value.dimensions
        content {
          name     = dimension.key
          operator = dimension.value.operator
          values   = dimension.value.values
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = var.web_test_criteria != null || (length(var.scopes) == 1 && alltrue([for id in var.scopes : strcontains(lower(id), "/providers/")])) || (try(trimspace(var.target_resource_type) != "", false) && try(trimspace(var.target_resource_location) != "", false))
      error_message = "Set target_resource_type and target_resource_location for multiple, group or subscription scopes."
    }
  }

  dynamic "dynamic_criteria" {
    for_each = var.dynamic_criteria[*]
    content {
      metric_name              = dynamic_criteria.value.metric_name
      metric_namespace         = dynamic_criteria.value.metric_namespace
      operator                 = dynamic_criteria.value.operator
      aggregation              = dynamic_criteria.value.aggregation
      alert_sensitivity        = dynamic_criteria.value.alert_sensitivity
      evaluation_total_count   = dynamic_criteria.value.evaluation_total_count
      evaluation_failure_count = dynamic_criteria.value.evaluation_failure_count
      ignore_data_before       = dynamic_criteria.value.ignore_data_before
      skip_metric_validation   = dynamic_criteria.value.skip_metric_validation
      dynamic "dimension" {
        for_each = dynamic_criteria.value.dimensions
        content {
          name     = dimension.key
          operator = dimension.value.operator
          values   = dimension.value.values
        }
      }
    }
  }

  dynamic "action" {
    for_each = var.action_group_ids
    content {
      action_group_id    = action.value
      webhook_properties = merge(var.webhook_properties, var.runbook_url == null ? {} : { runbook_url = var.runbook_url })
    }
  }
}
