terraform {
  required_version = ">= 1.6.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "3.9.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "3.6.3"
    }
  }
}

provider "docker" {
  host = var.docker_host
}

resource "docker_network" "catshop" {
  name = "catshop"
}

resource "docker_volume" "db_data" {
  name = "catshop-db-data"
}

resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_image" "nginx" {
  name         = "nginx:1.27-alpine"
  keep_locally = true
}

resource "random_password" "db" {
  length  = 24
  special = false
}

resource "docker_container" "db" {
  name  = "catshop-db"
  image = docker_image.postgres.image_id

  env = [
    "POSTGRES_DB=catshop",
    "POSTGRES_USER=catshop",
    "POSTGRES_PASSWORD=${random_password.db.result}",
  ]

  volumes {
    volume_name    = docker_volume.db_data.name
    container_path = "/var/lib/postgresql/data"
  }

  networks_advanced {
    name = docker_network.catshop.id
  }
}

resource "docker_container" "web" {
  count    = var.web_count
  name     = "catshop-web-${count.index}"
  hostname = "web-${count.index}"
  image    = docker_image.nginx.image_id

  upload {
    file    = "/etc/nginx/conf.d/default.conf"
    content = <<-EOT
      server {
        listen 80;

        location ~ /health$ {
          default_type text/plain;
          return 200 "ok\n";
        }

        location ~ /whoami$ {
          default_type text/plain;
          return 200 "$hostname\n";
        }
      }
    EOT
  }

  networks_advanced {
    name = docker_network.catshop.id
  }
}

resource "docker_container" "proxy" {
  name  = "catshop-proxy"
  image = docker_image.nginx.image_id

  upload {
    file = "/etc/nginx/conf.d/default.conf"
    content = templatefile("${path.module}/nginx.conf.tftpl", {
      upstreams = docker_container.web[*].name
    })
  }

  ports {
    internal = 80
    external = var.port
    ip       = var.bind_ip
  }

  networks_advanced {
    name = docker_network.catshop.id
  }
}
