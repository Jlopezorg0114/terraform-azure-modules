# -----------------------------------------------------------------------------
# variables.tf: the inputs the caller must fill in.
#
# Both inputs are full Azure resource IDs, which come from other modules'
# "id" outputs in terraform-azure-live. Never type them by hand.
# -----------------------------------------------------------------------------

# The subnet whose traffic is routed. Comes from the subnet module's "id" output.
variable "subnet_id" {
  description = "ID of the subnet to attach the route table to, e.g. /subscriptions/<id>/resourceGroups/<rg>/providers/Microsoft.Network/virtualNetworks/<vnet>/subnets/<subnet>."
  type        = string

  validation {
    # Regex breakdown:
    #   ^/subscriptions/[^/]+        /subscriptions/<anything except a slash>
    #   /resourceGroups/[^/]+        /resourceGroups/<name>
    #   /providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$
    # This rejects a plain name ("snet-aks") and an ID of the wrong type
    # (for example a route table ID passed by mistake).
    # The check is case-sensitive ("resourceGroups", not "resourcegroups"),
    # because the azurerm provider rejects other spellings with a much less
    # clear error. IDs from other modules' outputs always use this spelling.
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.subnet_id))
    error_message = "subnet_id must be a full subnet resource ID (/subscriptions/.../resourceGroups/.../providers/Microsoft.Network/virtualNetworks/.../subnets/...), not a name or another type of ID. Segment names are case-sensitive (resourceGroups, virtualNetworks, subnets)."
  }
}

# The route table to attach. Comes from the route-table module's "id" output.
variable "route_table_id" {
  description = "ID of the route table to attach, e.g. /subscriptions/<id>/resourceGroups/<rg>/providers/Microsoft.Network/routeTables/<route-table>."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.Network/routeTables/[^/]+$", var.route_table_id))
    error_message = "route_table_id must be a full route table resource ID (/subscriptions/.../resourceGroups/.../providers/Microsoft.Network/routeTables/...), not a name or another type of ID. Segment names are case-sensitive (resourceGroups, routeTables)."
  }
}
