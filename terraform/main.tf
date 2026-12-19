terraform {
  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.130"
    }
  }
}

locals {
  folder_id = "b1gaeorhus9iibgiqo4q"
  zone      = "ru-central1-d"
  prefix    = "cw02"
  domain    = "files.vvot26.itiscl.ru"
  pub-key   = "~/.ssh/id_ed25519.pub"
  dns_zone  = "ru-iticl-vvot26"
}

provider "yandex" {
  folder_id = local.folder_id
  zone      = local.zone
}
