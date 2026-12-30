output "id" {
  description = "Azure Monitor metric alert id."
  value       = azurerm_monitor_metric_alert.this.id
}

output "name" {
  description = "Azure Monitor metric alert name."
  value       = azurerm_monitor_metric_alert.this.name
}

output "severity" {
  description = "Severity."
  value       = azurerm_monitor_metric_alert.this.severity
}

output "scopes" {
  description = "Scopes."
  value       = azurerm_monitor_metric_alert.this.scopes
}

output "thresholds" {
  description = "Thresholds."
  value       = [for c in var.criteria : c.threshold]
}
