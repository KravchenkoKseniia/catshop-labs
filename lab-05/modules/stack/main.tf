terraform {
  required_providers {
    docker = {
      source = "kreuzwerker/docker"
    }
  }
}

locals {
  digest       = split("@", var.image)[1]
  database_url = "postgresql://catshop:${urlencode(var.db_password)}@${docker_container.db.name}:5432/catshop"
}

resource "docker_network" "env" {
  name = "catshop-${var.env}"
}

resource "docker_volume" "db_data" {
  name = "catshop-${var.env}-db"
}

resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_image" "nginx" {
  name         = "nginx:1.27-alpine"
  keep_locally = true
}

resource "docker_image" "app" {
  name         = var.image
  keep_locally = true
}

resource "docker_container" "db" {
  name  = "${var.env}-db"
  image = docker_image.postgres.image_id

  env = [
    "POSTGRES_DB=catshop",
    "POSTGRES_USER=catshop",
    "POSTGRES_PASSWORD=${var.db_password}",
  ]

  volumes {
    volume_name    = docker_volume.db_data.name
    container_path = "/var/lib/postgresql/data"
  }

  networks_advanced {
    name = docker_network.env.id
  }
}

resource "docker_container" "app" {
  count    = var.app_count
  name     = "${var.env}-app-${count.index}"
  hostname = "${var.env}-app-${count.index}"
  image    = docker_image.app.image_id

  env = [
    "APP_ENV=${var.env}",
    "CAT_GREETING=${var.cat_greeting}",
    "APP_SECRET=${var.app_secret}",
    "DATABASE_URL=${local.database_url}",
    "IMAGE_DIGEST=${local.digest}",
    "INSTANCE_ID=${var.env}-app-${count.index}",
    "PORT=8080",
  ]

  networks_advanced {
    name = docker_network.env.id
  }
}

resource "docker_container" "proxy" {
  name  = "${var.env}-proxy"
  image = docker_image.nginx.image_id

  upload {
    file = "/etc/nginx/conf.d/default.conf"
    content = templatefile("${path.module}/proxy.conf.tftpl", {
      upstreams = docker_container.app[*].name
    })
  }

  networks_advanced {
    name = docker_network.env.id
  }

  networks_advanced {
    name = var.edge_network
  }
}
