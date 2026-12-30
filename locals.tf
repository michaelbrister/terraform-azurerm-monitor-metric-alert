locals {
  generated_name = lower(join("-", compact(["alert", var.workload, var.environment, var.location_short, var.instance, var.rule_name])))
  name           = coalesce(var.name_override, local.generated_name)
  tags = merge(var.enable_default_tags ? {
    Environment = var.environment
    Workload    = var.workload
    ManagedBy   = "Terraform"
  } : {}, var.tags)
}

locals {
  minutes = {
    PT1M  = 1
    PT5M  = 5
    PT15M = 15
    PT30M = 30
    PT1H  = 60
    PT6H  = 360
    PT12H = 720
    P1D   = 1440
  }
}

locals {
  severities = { critical = 0, error = 1, warning = 2, informational = 3, verbose = 4 }
}
