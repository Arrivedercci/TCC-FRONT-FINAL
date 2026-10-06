# Etapa 1: compila o app Flutter para web.
# Versao fixa: a mesma usada no desenvolvimento. "stable" muda e quebra o pubspec.lock.
FROM ghcr.io/cirruslabs/flutter:3.22.2 AS build

# Endereco da API embutido no build (ver lib/dados/api/configuracao_da_api.dart).
# Para trocar no Dokku: dokku docker-options:add mercador-front build '--build-arg MERCADOR_API=...'
ARG MERCADOR_API=http://mercador.app.ic.ufba.br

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
