# 練習用。クラウドには何も作らず、バージョンを state に記録するだけ
terraform {
  required_version = "~> 1.17.0"
  # state は scripts/state.sh が、ブランチ state/production から取り出して保存する
  backend "local" {
    path = "../../.state/production.tfstate"
  }
}

variable "app_versions" {
  description = "アプリごとのバージョン。値は versions.auto.tfvars.json に置く"
  type        = map(string)
}

resource "terraform_data" "app" {
  for_each = var.app_versions
  input    = "${each.key}:${each.value}"
}

output "deployed" {
  description = "この環境に反映済みのバージョン"
  value       = { for name, app in terraform_data.app : name => app.output }
}
