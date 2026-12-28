output "proxy" {
  value = docker_container.proxy.name
}

output "app_copies" {
  value = docker_container.app[*].name
}

output "digest" {
  value = local.digest
}
