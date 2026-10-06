# Etapa 1: compila o app Flutter para web.
FROM ghcr.io/cirruslabs/flutter:stable AS build

# Endereco da API embutido no build (ver lib/dados/api/configuracao_da_api.dart).
# No Dokku: dokku docker-options:add mercador-front build '--build-arg MERCADOR_API=https://...'
ARG MERCADOR_API=http://localhost:8080

WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

COPY . .
RUN flutter build web --release --dart-define=MERCADOR_API=${MERCADOR_API}

# Etapa 2: serve os arquivos estaticos com nginx.
FROM nginx:alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/build/web /usr/share/nginx/html
EXPOSE 80
