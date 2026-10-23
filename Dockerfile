# Etapa 1: compila o app Flutter para web.
# Versao fixa: a mesma usada no desenvolvimento. "stable" muda e quebra o pubspec.lock.
FROM ghcr.io/cirruslabs/flutter:3.22.2 AS build

# Endereco da API embutido no build (ver lib/dados/api/configuracao_da_api.dart).
#
# O valor e de TEMPO DE COMPILACAO: trocar exige rebuild e push. O
# `docker-options:add --build-arg` que a linha abaixo sugeria NAO esta na lista
# de comandos permitidos do GRACO, entao o jeito de trocar e editar este ARG.
#
# HTTPS: RESOLVIDO em 23/10/2026. O backend passou a mapear 80 -> 8080 e
# 443 -> 8080, e https://mercador.app.ic.ufba.br responde.
#
# Esta linha ESTAVA em http:// e era a unica causa de o front nao conversar com
# o back depois que o TLS do front subiu. O sintoma enganava: a tela carregava
# inteira e nenhuma requisicao completava, sem erro visivel na interface.
#
# O esquema tem de ser o MESMO nos dois lados. Pagina em https chamando API em
# http e conteudo misto, e o navegador bloqueia ANTES de sair da maquina:
#
#   Mixed Content: The page at 'https://mercador-front.app.ic.ufba.br/' was
#   loaded over HTTPS, but requested an insecure resource
#   'http://mercador.app.ic.ufba.br/api/produtos?termo=leite'. This request has
#   been blocked; the content must be served over HTTPS.
#
# Como se reconhece sem abrir o console: a chamada http falha em ~1 ms, porque a
# requisicao nem e emitida. Falha de rede de verdade demora. Medido no navegador
# em 23/10: http falhou em 1 ms, https devolveu 200 em 419 ms com dados, e o
# CORS passou -- a chamada partiu da origem https do front.
ARG MERCADOR_API=https://mercador.app.ic.ufba.br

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
