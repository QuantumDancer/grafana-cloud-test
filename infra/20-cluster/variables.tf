variable "kubernetes_version" {
  description = "EKS Kubernetes version; bump deliberately, not implicitly"
  type        = string
  # Keep this on EKS *standard* support (extended support bills the
  # control-plane at a premium) — cheap to bump here since the cluster is
  # ephemeral anyway. 1.37 is standard until 2027-12-01 (per
  # `aws eks describe-cluster-versions`, checked 2026-12-21).
  default = "1.37"
}
