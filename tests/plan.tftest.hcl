mock_provider "azurerm" {}

variables {
  workload            = "Orders"
  environment         = "dev"
  location_short      = "eus"
  instance            = "01"
  resource_group_name = "rg-orders-dev-eus-01"
  rule_name           = "high-cpu"
  scopes              = ["/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.App/containerApps/ca-orders"]
  criteria = [{
    metric_namespace = "Microsoft.App/containerApps"
    metric_name      = "CpuPercentage"
    aggregation      = "Average"
    operator         = "GreaterThanOrEqual"
    threshold        = 80
    dimensions       = { podName = { values = ["*"] } }
  }]
}

run "rule_defaults" {
  command = plan
  assert {
    condition = (
      output.name == "alert-orders-dev-eus-01-high-cpu" &&
      azurerm_monitor_metric_alert.this.severity == 2 &&
      azurerm_monitor_metric_alert.this.frequency == "PT1M" &&
      azurerm_monitor_metric_alert.this.window_size == "PT5M" &&
      one(azurerm_monitor_metric_alert.this.criteria).threshold == 80 &&
      one(one(azurerm_monitor_metric_alert.this.criteria).dimension).operator == "Include" &&
      length(azurerm_monitor_metric_alert.this.action) == 0
    )
    error_message = "Unexpected rule defaults, dimensions or threshold."
  }
}
run "action_routing" {
  command = plan
  variables {
    enabled          = false
    action_group_ids = ["/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.Insights/actionGroups/ag-orders"]
  }
  assert {
    condition     = !azurerm_monitor_metric_alert.this.enabled && one(azurerm_monitor_metric_alert.this.action).action_group_id == var.action_group_ids[0]
    error_message = "The rule should preserve its action when disabled."
  }
}

run "adaptive" {
  command = plan
  variables {
    severity_alias     = "critical"
    criteria           = []
    dynamic_criteria   = { metric_name = "Requests", metric_namespace = "Microsoft.App/containerApps", aggregation = "Total", operator = "GreaterOrLessThan", evaluation_failure_count = 2 }
    action_group_ids   = ["/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.Insights/actionGroups/ag-orders"]
    runbook_url        = "https://example.invalid/guide"
    webhook_properties = { team = "ops" }
  }
  assert {
    condition     = output.severity == 0 && one(azurerm_monitor_metric_alert.this.dynamic_criteria).evaluation_failure_count == 2 && one(azurerm_monitor_metric_alert.this.action).webhook_properties.runbook_url == var.runbook_url && one(azurerm_monitor_metric_alert.this.action).webhook_properties.team == "ops"
    error_message = "Incorrect dynamic criteria or webhook properties."
  }
}

run "missing_target" {
  command = plan
  variables { scopes = ["/subscriptions/11111111-1111-4111-8111-111111111111"] }
  expect_failures = [azurerm_monitor_metric_alert.this]
}

run "availability" {
  command = plan
  variables {
    criteria          = []
    scopes            = ["/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.Insights/webTests/webtest-orders-dev", "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.Insights/components/appi-orders-dev"]
    web_test_criteria = { web_test_id = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.Insights/webTests/webtest-orders-dev", component_id = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.Insights/components/appi-orders-dev", failed_location_count = 2 }
  }
  assert {
    condition     = one(azurerm_monitor_metric_alert.this.application_insights_web_test_location_availability_criteria).failed_location_count == 2
    error_message = "Expected the failed location criterion."
  }
}

run "reject_mixed_availability_and_static" {
  command = plan
  variables {
    scopes            = ["/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.Insights/webTests/webtest-orders-dev", "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.Insights/components/appi-orders-dev"]
    web_test_criteria = { web_test_id = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.Insights/webTests/webtest-orders-dev", component_id = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.Insights/components/appi-orders-dev", failed_location_count = 2 }
  }
  expect_failures = [var.criteria]
}
