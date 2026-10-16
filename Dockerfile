# Etapa 1: compila o app Flutter para web.
# Versao fixa: a mesma usada no desenvolvimento. "stable" muda e quebra o pubspec.lock.
FROM ghcr.io/cirruslabs/flutter:3.22.2 AS build

# Endereco da API embutido no build (ver lib/dados/api/configuracao_da_api.dart).
#
# O valor e de TEMPO DE COMPILACAO: trocar exige rebuild e push. O
# `docker-options:add --build-arg` que a linha abaixo sugeria NAO esta na lista
# de comandos permitidos do GRACO, entao o jeito de trocar e editar este ARG.
#
# HTTPS: TENTADO E REVERTIDO em 14/10/2026. O IC tem certificado curinga, mas
# https://mercador.app.ic.ufba.br devolve erro de certificado -- provavelmente o
# curinga e para *.ic.ufba.br, que NAO cobre nomes dois niveis abaixo
# (mercador.app.ic.ufba.br), ou os apps nao estao mapeados na 443. A verificar
# com `curl.exe -vI` no nome servido.
#
# Quando o TLS estiver resolvido, trocar por https:// e dar push. O CORS do
# backend ja aceita as duas origens do front, entao e so esta linha.
#
# O esquema tem de ser o MESMO nos dois lados: pagina em https chamando API em
# http e conteudo misto, e o navegador bloqueia sem avisar -- a tela carrega e
# nenhuma requisicao completa.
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
