# -----------------------------------------------------------------------------
# variables.tf: the inputs the caller must fill in.
#
# Both inputs are full Azure resource IDs, which come from other modules'
# "id" outputs in terraform-azure-live. Never type them by hand.
# -----------------------------------------------------------------------------

# The subnet to protect. Comes from the subnet module's "id" output.
variable "subnet_id" {
  description = "ID of the subnet to attach the network security group to, e.g. /subscriptions/<id>/resourceGroups/<rg>/providers/Microsoft.Network/virtualNetworks/<vnet>/subnets/<subnet>."
  type        = string

  validation {
    # Regex breakdown:
    #   ^/subscriptions/[^/]+        /subscriptions/<anything except a slash>
    #   /resourceGroups/[^/]+        /resourceGroups/<name>
    #   /providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$
    # This rejects a plain name ("snet-aks") and an ID of the wrong type
    # (for example an NSG ID passed by mistake).
    # The check is case-sensitive ("resourceGroups", not "resourcegroups"),
    # because the azurerm provider rejects other spellings with a much less
    # clear error. IDs from other modules' outputs always use this spelling.
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.subnet_id))
    error_message = "subnet_id must be a full subnet resource ID (/subscriptions/.../resourceGroups/.../providers/Microsoft.Network/virtualNetworks/.../subnets/...), not a name or another type of ID. Segment names are case-sensitive (resourceGroups, virtualNetworks, subnets)."
  }
}

# The NSG to attach. Comes from the network-security-group module's "id" output.
variable "network_security_group_id" {
  description = "ID of the network security group to attach, e.g. /subscriptions/<id>/resourceGroups/<rg>/providers/Microsoft.Network/networkSecurityGroups/<nsg>."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.Network/networkSecurityGroups/[^/]+$", var.network_security_group_id))
    error_message = "network_security_group_id must be a full network security group resource ID (/subscriptions/.../resourceGroups/.../providers/Microsoft.Network/networkSecurityGroups/...), not a name or another type of ID."
  }
}
