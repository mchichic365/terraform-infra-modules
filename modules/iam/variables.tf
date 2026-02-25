variable "cluster_name" {
  type = string
}

variable "oidc_provider_arn" {
  type = string
}

variable "oidc_provider_url" {
  type = string
}

variable "irsa_roles" {
  type = map(object({
    namespace       = string
    service_account = string
    policy_json     = string
  }))
  default = {}
}

variable "create_alb_controller_role" {
  type    = bool
  default = true
}

variable "create_external_secrets_role" {
  type    = bool
  default = true
}

variable "tags" {
  type    = map(string)
  default = {}
}