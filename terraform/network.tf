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
