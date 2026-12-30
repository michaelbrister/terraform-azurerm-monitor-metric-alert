variable "workload" {
  description = "Short workload or application name used in CAF naming (alert-<workload>-<environment>[-region][-instance])."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$", lower(var.workload))) && !strcontains(var.workload, "--")
    error_message = "workload must contain only alphanumeric characters and single hyphens, and cannot start or end with a hyphen."
  }
}

variable "environment" {
  description = "Environment identifier used in CAF naming and default tags (e.g., dev, test, stg, prod)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$", lower(var.environment))) && !strcontains(var.environment, "--")
    error_message = "environment must contain only alphanumeric characters and single hyphens, and cannot start or end with a hyphen."
  }
}

variable "location_short" {
  description = "Optional short Azure region code for CAF naming (e.g., eus, eus2, wus2, weu, neu, uks, cac). Omit to keep names shorter."
  type        = string
  default     = null

  validation {
    condition     = var.location_short == null ? true : can(regex("^[a-z0-9]{2,8}$", lower(var.location_short)))
    error_message = "location_short must be 2 to 8 alphanumeric characters (e.g., eus, eus2, weu)."
  }
}

variable "instance" {
  description = "Optional instance suffix for CAF naming when deploying multiple instances (e.g., 001, 01)."
  type        = string
  default     = null

  validation {
    condition     = var.instance == null ? true : can(regex("^[a-z0-9]{1,6}$", lower(var.instance)))
    error_message = "instance must be 1 to 6 alphanumeric characters (e.g., 001)."
  }
}


variable "resource_group_name" {
  description = "Resource group that owns this Azure Monitor resource."
  type        = string
}

variable "name_override" {
  description = "Explicit resource name in place of the generated name."
  type        = string
  default     = null
  validation {
    condition     = var.name_override == null ? true : trimspace(var.name_override) != ""
    error_message = "name_override cannot be blank."
  }
}

variable "enabled" {
  description = "Enable the resource without changing its Terraform address."
  type        = bool
  default     = true
  nullable    = false
}

variable "tags" {
  description = "Tags merged over the workload, environment and Terraform defaults."
  type        = map(string)
  default     = {}
  nullable    = false
}

variable "rule_name" {
  description = "Unique rule suffix such as high-cpu."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^[a-zA-Z0-9]+(-[a-zA-Z0-9]+)*$", var.rule_name))
    error_message = "Use alphanumeric words separated by single hyphens."
  }
}

variable "description" {
  description = "Explanation included with the alert."
  type        = string
  default     = null
}

variable "scopes" {
  description = "Azure resource IDs to monitor."
  type        = set(string)
  nullable    = false
  validation {
    condition     = length(var.scopes) > 0 && alltrue([for id in var.scopes : can(regex("(?i)^/subscriptions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}(/resourcegroups/[^/]+)?(/providers/[^/]+(/[^/]+/[^/]+)+)?$", id))])
    error_message = "Supply at least one Azure subscription or resource ID."
  }
}

variable "target_resource_type" {
  description = "Resource type for multi-resource, resource group or subscription scopes."
  type        = string
  default     = null
}

variable "target_resource_location" {
  description = "Target region for multi-resource, resource group or subscription scopes."
  type        = string
  default     = null
}

variable "severity" {
  description = "Azure severity from 0 (critical) to 4 (verbose)."
  type        = number
  default     = 2
  nullable    = false
  validation {
    condition     = contains([0, 1, 2, 3, 4], var.severity)
    error_message = "severity must be an integer from 0 to 4."
  }
}

variable "frequency" {
  description = "ISO 8601 evaluation interval."
  type        = string
  default     = "PT1M"
  nullable    = false
  validation {
    condition     = contains(["PT1M", "PT5M", "PT15M", "PT30M", "PT1H"], var.frequency)
    error_message = "Unsupported metric alert frequency."
  }
}

variable "window_size" {
  description = "ISO 8601 aggregation period, at least as long as frequency."
  type        = string
  default     = "PT5M"
  nullable    = false
  validation {
    condition     = try(local.minutes[var.window_size] >= local.minutes[var.frequency], false)
    error_message = "Use a supported window at least as long as frequency."
  }
}

variable "auto_mitigate" {
  description = "Resolve the alert when its condition clears."
  type        = bool
  default     = true
}

variable "criteria" {
  description = "Static threshold conditions. All conditions must be met for the alert to fire."
  type = list(object({
    metric_namespace       = string
    metric_name            = string
    aggregation            = string
    operator               = string
    threshold              = number
    skip_metric_validation = optional(bool, false)
    dimensions = optional(map(object({
      operator = optional(string, "Include")
      values   = list(string)
    })), {})
  }))
  default  = []
  nullable = false
  validation {
    condition = length([for active in [length(var.criteria) > 0, var.dynamic_criteria != null, var.web_test_criteria != null] : active if active]) == 1 && alltrue([for c in var.criteria :
      trimspace(c.metric_namespace) != "" && trimspace(c.metric_name) != "" &&
      contains(["Average", "Count", "Minimum", "Maximum", "Total"], c.aggregation) &&
      contains(["Equals", "GreaterThan", "GreaterThanOrEqual", "LessThan", "LessThanOrEqual"], c.operator) &&
      c.threshold != null && alltrue([for name, dim in c.dimensions :
        trimspace(name) != "" && contains(["Include", "Exclude", "StartsWith"], dim.operator) && length(dim.values) > 0 && alltrue([for value in dim.values : trimspace(value) != ""])
      ])
    ])
    error_message = "Choose one valid criterion type (static, dynamic or availability)."
  }
}

variable "action_group_ids" {
  description = "Action group resource IDs notified by this rule."
  validation {
    condition     = alltrue([for id in var.action_group_ids : can(regex("(?i)^/subscriptions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/resourcegroups/[^/]+/providers/microsoft[.]insights/actiongroups/[^/]+$", id))]) && length(distinct([for id in var.action_group_ids : lower(id)])) == length(var.action_group_ids)
    error_message = "Supply unique Microsoft.Insights action group IDs."
  }
  type     = list(string)
  default  = []
  nullable = false
}

variable "enable_default_tags" {
  description = "Include workload, environment and management tags."
  type        = bool
  default     = true
  nullable    = false
}

variable "severity_alias" {
  description = "Optional named severity overriding severity."
  type        = string
  default     = null
  validation {
    condition     = var.severity_alias == null ? true : contains(keys(local.severities), lower(var.severity_alias))
    error_message = "Use critical, error, warning, informational or verbose."
  }
}

variable "webhook_properties" {
  description = "Additional properties for every action."
  type        = map(string)
  default     = {}
  nullable    = false
}

variable "runbook_url" {
  description = "Optional HTTPS remediation guide attached as the runbook_url action property."
  type        = string
  default     = null
  validation {
    condition     = var.runbook_url == null ? true : startswith(var.runbook_url, "https://")
    error_message = "Use an HTTPS runbook URL."
  }
}

variable "dynamic_criteria" {
  description = "One adaptive threshold. Omit static criteria when using it."
  type = object({
    metric_namespace         = string
    metric_name              = string
    operator                 = string
    aggregation              = string
    alert_sensitivity        = optional(string, "Medium")
    evaluation_total_count   = optional(number, 4)
    evaluation_failure_count = optional(number, 4)
    ignore_data_before       = optional(string)
    skip_metric_validation   = optional(bool, false)
    dimensions               = optional(map(object({ operator = optional(string, "Include"), values = list(string) })), {})
  })
  default = null
  validation {
    condition = var.dynamic_criteria == null ? true : alltrue([for c in [var.dynamic_criteria] :
      contains(["Low", "Medium", "High"], c.alert_sensitivity) &&
      contains(["GreaterThan", "LessThan", "GreaterOrLessThan"], c.operator) &&
      contains(["Average", "Count", "Minimum", "Maximum", "Total"], c.aggregation) &&
      trimspace(c.metric_name) != "" && trimspace(c.metric_namespace) != "" &&
      c.evaluation_failure_count >= 1 && c.evaluation_failure_count <= c.evaluation_total_count &&
      floor(c.evaluation_failure_count) == c.evaluation_failure_count && floor(c.evaluation_total_count) == c.evaluation_total_count &&
      alltrue([for name, dim in c.dimensions : trimspace(name) != "" && contains(["Include", "Exclude", "StartsWith"], dim.operator) && length(dim.values) > 0 && alltrue([for value in dim.values : trimspace(value) != ""])])
    ])
    error_message = "Invalid dynamic criterion, sensitivity, dimensions or evaluation counts."
  }
}

variable "web_test_criteria" {
  description = "Availability criterion for an Application Insights component and standard web test."
  type        = object({ component_id = string, web_test_id = string, failed_location_count = number })
  default     = null
  validation {
    condition     = var.web_test_criteria == null ? true : try(var.web_test_criteria.failed_location_count >= 1 && floor(var.web_test_criteria.failed_location_count) == var.web_test_criteria.failed_location_count && length(var.scopes) == 2 && contains(var.scopes, var.web_test_criteria.component_id) && contains(var.scopes, var.web_test_criteria.web_test_id), false)
    error_message = "Use a positive whole failed location count and scope the rule to the component and web test."
  }
}
