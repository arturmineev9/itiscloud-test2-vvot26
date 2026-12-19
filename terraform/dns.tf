data "yandex_dns_zone" "existing" {
  name = local.dns_zone
}

resource "yandex_dns_recordset" "nextcloud" {
  zone_id = data.yandex_dns_zone.existing.id
  name    = "${local.domain}."
  type    = "A"
  ttl     = 600
  data    = [yandex_compute_instance.vm.network_interface[0].nat_ip_address]
}
