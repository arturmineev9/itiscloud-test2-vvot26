# Контрольная работа № 2: Nextcloud в Yandex Cloud

Terraform создаёт сеть, подсеть, группу безопасности, прерываемую ВМ Ubuntu 24.04 и A-запись в существующей публичной DNS-зоне. Ansible устанавливает Apache 2.4, PHP 8.3, PostgreSQL 16 и Nextcloud **30.0.17** из официального архива.

Существующая зона `vvot26.itiscl.ru` имеет имя `ru-iticl-vvot26`. По сообщению студента, преподаватель подтвердил использование этого имени. Terraform только читает зону и управляет созданной записью `files.vvot26.itiscl.ru.`. ВМ и подсеть размещаются в `ru-central1-d` согласно рекомендации преподавателя.

По условиям задания сервис работает по HTTP без TLS: используйте только учебные данные и тестовые пароли.

## Структура проекта

- `terraform/main.tf` — провайдер и локальные настройки; `network.tf`, `compute.tf` и `dns.tf` описывают сеть, ВМ и DNS-запись; `outputs.tf` выводит публичный IP. Все эти файлы вместе составляют один root-модуль Terraform.
- `ansible/playbook.yml` задаёт общий порядок установки. В `ansible/tasks/` расположены отдельные шаги: пакеты, PostgreSQL, Nextcloud и Apache. Шаблон сайта находится в `ansible/templates/`.

## Подготовка в Ubuntu WSL

Нужны Terraform, Yandex Cloud CLI с доступом к каталогу, Ansible с коллекциями из `ansible/requirements.yml`, `dig`, `ssh` и пара SSH-ключей. Проверьте значения в `terraform/main.tf`: каталог, зона размещения, имя DNS-зоны, домен и путь к публичному ключу. Диапазон подсети не должен пересекаться с другими подсетями каталога.

```bash
ansible-galaxy collection install -r ansible/requirements.yml
export YC_TOKEN="$(yc iam create-token)"
cd terraform
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
terraform output -raw vm_public_ip
```

IAM-токен ограничен по времени: при необходимости снова выполните `export YC_TOKEN="$(yc iam create-token)"`. State и каталог `.terraform` не публикуются.

## Установка

Выполните из корня репозитория после успешного `terraform apply`:

```bash
IP="$(terraform -chdir=terraform output -raw vm_public_ip)"
printf '[nextcloud]\ncloud-vm ansible_host=%s ansible_user=ubuntu\n' "$IP" > ansible/inventory
read -rs -p 'Пароль базы: ' NEXTCLOUD_DB_PASSWORD; echo
read -rs -p 'Пароль администратора: ' NEXTCLOUD_ADMIN_PASSWORD; echo
export NEXTCLOUD_DB_PASSWORD NEXTCLOUD_ADMIN_PASSWORD
ansible-playbook -i ansible/inventory ansible/playbook.yml
```

Используйте случайные пароли и сохраните их в надёжном месте вне репозитория. При первом подключении SSH попросит проверить отпечаток ключа сервера. Логин Nextcloud — `admin`. Повторный запуск требует тех же паролей; инвентарь создаётся заново при изменении IP.

Playbook сначала устанавливает зависимости и `acl`, затем создаёт пользователя и базу PostgreSQL, скачивает архив с проверкой SHA-256 и запускает установку `occ` только при отсутствии `config.php`. Шаблон Apache использует имя домена и IP из инвентаря, а обработчик перезагружает Apache при изменениях настроек. `trusted_domains` разрешает оба адреса.

## Проверка и удаление

```bash
dig +short files.vvot26.itiscl.ru
yc dns zone list-records ru-iticl-vvot26
curl -sI http://files.vvot26.itiscl.ru/
curl -sI "http://$IP/"
ansible-playbook -i ansible/inventory ansible/playbook.yml
terraform -chdir=terraform plan
```

Проверочные HTTP-запросы должны возвращать 200 или 302; откройте домен и IP в браузере и войдите как `admin`. Повторный playbook должен завершиться без ошибок и изменений; повторный Terraform plan должен сообщить `No changes`. На ВМ можно показать каталог `/var/www/nextcloud`, сайт `/etc/apache2/sites-available/nextcloud.conf` и базу командой `sudo -u postgres psql -l`.

После демонстрации удалите созданные ресурсы той же конфигурацией:

```bash
export YC_TOKEN="$(yc iam create-token)"
terraform -chdir=terraform destroy
yc dns zone list-records ru-iticl-vvot26
yc compute instance list
```

Удаление диска уничтожает данные Nextcloud. Существующая DNS-зона остаётся; удаляется только созданная Terraform запись.
