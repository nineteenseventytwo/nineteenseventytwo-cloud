output "kms_key_arns" {
  description = "The two platform CMKs. The SOPS key also encrypts the Longhorn backup bucket; the unseal key does nothing until Vault lands."
  value = {
    sops         = aws_kms_key.sops.arn
    vault_unseal = aws_kms_key.vault_unseal.arn
  }
}

output "kms_key_aliases" {
  description = "Aliases for the platform CMKs. Vault's seal stanza and the SOPS config refer to these, so a key replacement is not a config change everywhere."
  value = {
    sops         = aws_kms_alias.sops.name
    vault_unseal = aws_kms_alias.vault_unseal.name
  }
}

output "longhorn_backup_target" {
  description = "Longhorn backup target URL, ready to paste into the platform repo's Longhorn values."
  value       = "s3://${aws_s3_bucket.longhorn.id}@${module.cfg.regions.primary}/"
}

output "jwks_bucket" {
  description = "Public OIDC discovery bucket, or null while create_jwks_bucket is false."
  value       = try(aws_s3_bucket.jwks[0].id, null)
}

# The Cloudflare Worker at oidc.<domain> fetches from this hostname. It is the
# regional REST endpoint, not the website endpoint: the bucket policy denies
# aws:SecureTransport=false, and the website endpoint is HTTP-only, so the
# usual "CNAME to the website endpoint" shortcut is closed off here by design.
output "jwks_origin_host" {
  description = "S3 REST endpoint the Cloudflare Worker proxies to. Paste into the Worker's ORIGIN_HOST binding."
  value       = try("${aws_s3_bucket.jwks[0].id}.s3.${module.cfg.regions.primary}.amazonaws.com", null)
}

output "cluster_oidc_issuer" {
  description = "The issuer URL baked into kubeadm's service-account-issuer. Immutable for the life of the cluster."
  value       = module.cfg.cluster.oidc_issuer
}

output "cluster_oidc_provider_arn" {
  description = "IAM OIDC provider for the cluster issuer, or null before it is registered."
  value       = local.cluster_oidc_provider_arn
}

# The handover to nineteenseventytwo-platform. Each of these goes on a
# ServiceAccount as eks.amazonaws.com/role-arn; nothing else about the pod
# changes, and no secret is created anywhere.
output "cluster_role_arns" {
  description = "IRSA-style role ARNs by workload, for the ServiceAccount annotations in the platform repo."
  value = {
    vault_unseal    = try(module.role_vault_unseal[0].arn, null)
    longhorn_backup = try(module.role_longhorn_backup[0].arn, null)
    gig_judge       = try(module.role_gig_judge[0].arn, null)
  }
}

output "vpc_id" {
  description = "The private VPC, or null while enable_vpc is false."
  value       = try(aws_vpc.this[0].id, null)
}

output "private_subnet_ids" {
  description = "Private subnet IDs for the Tailscale subnet router and any future cloud worker."
  value       = aws_subnet.private[*].id
}

output "site_bucket" {
  description = "The website's bucket. The web repo's deploy workflow syncs into it."
  value       = aws_s3_bucket.site.id
}

output "site_deploy_role_arn" {
  description = "Role the web repo's deploy job assumes (environment aws-prod only)."
  value       = module.role_site_deploy.arn
}

output "site_certificate_status" {
  description = "PENDING_VALIDATION until the record below exists in Cloudflare; ISSUED after."
  value       = aws_acm_certificate.site.status
}

output "site_certificate_validation" {
  description = "Add in Cloudflare as a CNAME, DNS only (grey cloud), not proxied."
  value = [
    for o in aws_acm_certificate.site.domain_validation_options : {
      name  = o.resource_record_name
      type  = o.resource_record_type
      value = o.resource_record_value
    }
  ]
}

output "site_distribution_id" {
  description = "Set as CLOUDFRONT_DISTRIBUTION_ID in the web repo's Actions variables."
  value       = aws_cloudfront_distribution.site.id
}

output "site_distribution_domain" {
  description = "Target for the sev CNAME in Cloudflare (proxied, SSL mode Full (strict))."
  value       = aws_cloudfront_distribution.site.domain_name
}
