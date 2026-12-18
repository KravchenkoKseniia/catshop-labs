terraform {
  required_version = ">= 1.6.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "3.9.0"
    }
  }
}

provider "docker" {
  host = var.docker_host

  registry_auth {
    address  = "ghcr.io"
    username = var.registry_user
    password = var.registry_password
  }
}

module "stack" {
  source = "../../modules/stack"

  env          = "integration"
  image        = var.image
  db_password  = var.db_password
  app_secret   = var.app_secret
  cat_greeting = var.cat_greeting
}
