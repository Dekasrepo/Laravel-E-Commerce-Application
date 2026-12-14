# syntax=docker/dockerfile:1

FROM amazonlinux:2023

ENV TERM=xterm \
    LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8

# Non-sensitive build-time configuration only.
ARG GITHUB_USERNAME
ARG REPOSITORY_NAME
ARG APPLICATION_CODE_FILE_NAME
ARG RDS_ENDPOINT
ARG RDS_DB_NAME
ARG RDS_DB_USERNAME
ARG DOMAIN_NAME

ENV GITHUB_USERNAME=${GITHUB_USERNAME} \
    REPOSITORY_NAME=${REPOSITORY_NAME} \
    APPLICATION_CODE_FILE_NAME=${APPLICATION_CODE_FILE_NAME} \
    RDS_ENDPOINT=${RDS_ENDPOINT} \
    RDS_DB_NAME=${RDS_DB_NAME} \
    RDS_DB_USERNAME=${RDS_DB_USERNAME} \
    DOMAIN_NAME=${DOMAIN_NAME}

RUN dnf update -y && \
    dnf install -y git git-lfs unzip httpd php php-cli php-fpm php-mysqlnd \
      php-bcmath php-mbstring php-openssl php-pdo php-gd php-tokenizer \
      php-xml php-curl jq glibc-langpack-en && \
    dnf clean all

# Enable Apache rewrite rules and allow PHP-FPM workers to receive runtime
# environment variables supplied by the container entrypoint.
RUN sed -i '/<Directory "\/var\/www\/html">/,/<\/Directory>/ s/AllowOverride None/AllowOverride All/' /etc/httpd/conf/httpd.conf && \
    sed -i 's/^;clear_env = no/clear_env = no/' /etc/php-fpm.d/www.conf

WORKDIR /var/www/html

# The source repository is private; its token is mounted only for this build step.
RUN --mount=type=secret,id=personal_access_token \
    PERSONAL_ACCESS_TOKEN="$(cat /run/secrets/personal_access_token)" && \
    git clone "https://${PERSONAL_ACCESS_TOKEN}@github.com/${GITHUB_USERNAME}/${REPOSITORY_NAME}.git" .

# Pull Git LFS objects, then remove Git metadata (including the authenticated
# remote URL) from the final image filesystem.
RUN git lfs install && git lfs pull && rm -rf .git

RUN unzip "${APPLICATION_CODE_FILE_NAME}.zip" && \
    cp -R "${APPLICATION_CODE_FILE_NAME}/." /var/www/html/ && \
    rm -rf "${APPLICATION_CODE_FILE_NAME}" "${APPLICATION_CODE_FILE_NAME}.zip"

# Keep the database password out of build arguments and image layers. It is
# injected at container startup from the Secrets Store CSI volume.
RUN sed -i "/^APP_URL=/ s|=.*$|=https://${DOMAIN_NAME}/|" .env && \
    sed -i "/^DB_HOST=/ s|=.*$|=${RDS_ENDPOINT}|" .env && \
    sed -i "/^DB_DATABASE=/ s|=.*$|=${RDS_DB_NAME}|" .env && \
    sed -i "/^DB_USERNAME=/ s|=.*$|=${RDS_DB_USERNAME}|" .env

COPY AppServiceProvider.php app/Providers/AppServiceProvider.php
COPY start-services.sh /usr/local/bin/start-services.sh

RUN chown -R apache:apache /var/www/html && \
    chmod -R u=rwX,g=rX,o=rX /var/www/html && \
    chmod -R ug+rwX /var/www/html/storage /var/www/html/bootstrap/cache && \
    chmod 0755 /usr/local/bin/start-services.sh

EXPOSE 80

CMD ["/usr/local/bin/start-services.sh"]
