plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

# Checks values Terraform itself cannot validate before apply, such as VM sizes
plugin "azurerm" {
  enabled = true
  version = "0.33.0"
  source  = "github.com/terraform-linters/tflint-ruleset-azurerm"
}
