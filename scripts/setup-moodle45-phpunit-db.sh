#!/usr/bin/env bash
set -euo pipefail

# MySQL runs its initialization scripts only when the data volume is empty.
# Apply the dedicated database grant explicitly so existing volumes work too.
kubectl -n moodle exec deploy/mysql -- bash -euc '
    if [[ ! "$MYSQL_USER" =~ ^[a-zA-Z0-9_.-]+$ ]]; then
        echo "Unsupported MySQL account name for PHPUnit database provisioning." >&2
        exit 1
    fi

    MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql --user=root <<SQL
CREATE DATABASE IF NOT EXISTS moodle45_phpunit
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
GRANT ALL PRIVILEGES ON \`moodle45\_phpunit\`.* TO \`$MYSQL_USER\`@\`%\`;
SQL
'
