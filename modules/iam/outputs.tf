output "irsa_role_arns" {
  description = "Map of IRSA role ARNs"
  value       = { for k, v in aws_iam_role.irsa : k => v.arn }
}

output "alb_controller_role_arn" {
  value = var.create_alb_controller_role ? aws_iam_role.alb_controller[0].arn : null
}

output "external_secrets_role_arn" {
  value = var.create_external_secrets_role ? aws_iam_role.external_secrets[0].arn : null
}