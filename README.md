# Nextcloud в Yandex Cloud

Terraform создаёт инфраструктуру и DNS-запись; Ansible устанавливает Nextcloud **30.0.17**, Apache, PHP и PostgreSQL.

Нужны Terraform, Yandex Cloud CLI с доступом к каталогу, Ansible, SSH-ключ и существующая публичная DNS-зона. Настройки каталога, зоны и ключа находятся в `terraform/main.tf`.

## Развёртывание

Команды выполняются из корня репозитория в Ubuntu WSL:

```bash
ansible-galaxy collection install -r ansible/requirements.yml
export YC_TOKEN="$(yc iam create-token)"
terraform -chdir=terraform init
terraform -chdir=terraform apply

IP="$(terraform -chdir=terraform output -raw vm_public_ip)"
printf '[nextcloud]\ncloud-vm ansible_host=%s ansible_user=ubuntu\n' "$IP" > ansible/inventory
read -rs -p 'Пароль базы: ' NEXTCLOUD_DB_PASSWORD; echo
read -rs -p 'Пароль администратора: ' NEXTCLOUD_ADMIN_PASSWORD; echo
export NEXTCLOUD_DB_PASSWORD NEXTCLOUD_ADMIN_PASSWORD
ansible-playbook -i ansible/inventory ansible/playbook.yml
```

Используйте случайные пароли и храните их вне репозитория. Логин Nextcloud — `admin`.

## Проверка и удаление

```bash
dig +short files.vvot26.itiscl.ru
yc dns zone list-records ru-iticl-vvot26
curl -sI http://files.vvot26.itiscl.ru/
curl -sI "http://$IP/"
```

Для удаления ресурсов:

```bash
export YC_TOKEN="$(yc iam create-token)"
terraform -chdir=terraform destroy
```

Nextcloud доступен по `http://files.vvot26.itiscl.ru/` и публичному IP. HTTP не шифрует данные — используйте только тестовые данные. При удалении ВМ её файлы теряются; существующая DNS-зона сохраняется.
