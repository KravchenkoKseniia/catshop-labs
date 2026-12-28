output "url" {
  value = "${trimsuffix(var.public_url, "/")}/integration/"
}

output "digest" {
  value = module.stack.digest
}

output "app_copies" {
  value = module.stack.app_copies
}
