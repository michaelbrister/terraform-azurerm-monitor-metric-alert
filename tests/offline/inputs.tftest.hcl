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

run "generated_name" {
  command = plan
  assert {
    condition     = local.name == "alert-orders-dev-eus-01-high-cpu"
    error_message = "Generated name changed."
  }
}
run "custom_name" {
  command = plan
  variables { name_override = "custom-name" }
  assert {
    condition     = local.name == "custom-name"
    error_message = "Explicit name ignored."
  }
}

run "empty_scopes" {
  command = plan
  variables { scopes = [] }
  expect_failures = [var.scopes]
}

run "empty_criteria" {
  command = plan
  variables { criteria = [] }
  expect_failures = [var.criteria]
}

run "invalid_severity" {
  command = plan
  variables { severity = 5 }
  expect_failures = [var.severity]
}

run "short_window" {
  command = plan
  variables { frequency = "PT15M" }
  expect_failures = [var.window_size]
}

run "unsupported_operator" {
  command = plan
  variables {
    criteria = [{
      metric_namespace = "Microsoft.App/containerApps"
      metric_name      = "Replicas"
      aggregation      = "Average"
      operator         = "NotEquals"
      threshold        = 1
    }]
  }
  expect_failures = [var.criteria]
}

run "invalid_group" {
  command = plan
  variables { action_group_ids = ["bad"] }
  expect_failures = [var.action_group_ids]
}
run "both_types" {
  command = plan
  variables { dynamic_criteria = { metric_name = "Requests", metric_namespace = "Microsoft.App/containerApps", aggregation = "Total", operator = "GreaterThan" } }
  expect_failures = [var.criteria]
}
