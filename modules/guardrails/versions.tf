terraform {
  # Say which provider this module needs, but leave the version to the
  # environments that call it (envs/*/versions.tf pins it).
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}
