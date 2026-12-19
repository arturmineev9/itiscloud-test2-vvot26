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

data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2404-lts"
}

data "yandex_dns_zone" "existing" {
  name = local.dns_zone
}

resource "yandex_vpc_network" "network" {
  name = "${local.prefix}-network"
}

resource "yandex_vpc_subnet" "subnet" {
  name           = "${local.prefix}-subnet"
  zone           = local.zone
  network_id     = yandex_vpc_network.network.id
  v4_cidr_blocks = ["10.26.2.0/24"]
}

resource "yandex_vpc_security_group" "vm" {
  name       = "${local.prefix}-security-group"
  network_id = yandex_vpc_network.network.id

  dynamic "ingress" {
    for_each = [22, 80]
    content {
      protocol       = "TCP"
      port           = ingress.value
      v4_cidr_blocks = ["0.0.0.0/0"]
    }
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_compute_instance" "vm" {
  name        = "${local.prefix}-nextcloud"
  platform_id = "standard-v3"
  zone        = local.zone

  resources {
    cores         = 4
    memory        = 8
    core_fraction = 100
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      type     = "network-ssd"
      size     = 20
    }
  }

  scheduling_policy {
    preemptible = true
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.subnet.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.vm.id]
  }

  metadata = {
    ssh-keys = "ubuntu:${file(pathexpand(local.pub-key))}"
  }
}

resource "yandex_dns_recordset" "nextcloud" {
  zone_id = data.yandex_dns_zone.existing.id
  name    = "${local.domain}."
  type    = "A"
  ttl     = 600
  data    = [yandex_compute_instance.vm.network_interface[0].nat_ip_address]
}

output "vm_public_ip" {
  value = yandex_compute_instance.vm.network_interface[0].nat_ip_address
}
