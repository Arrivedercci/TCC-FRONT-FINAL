# Mercador — aplicativo

Cliente Flutter (web e mobile) do recomendador de mercados.

## Como rodar

    flutter pub get
    flutter run -d chrome --dart-define=MERCADOR_API=http://localhost:8080
    flutter run -d android --dart-define=MERCADOR_API=http://10.0.2.2:8080

O endereco da API e injetado em tempo de compilacao por `--dart-define`.
Sem ele, o padrao e `http://localhost:8080`, que serve para o Chrome mas nao
para o emulador Android (ali o host e 10.0.2.2).

O backend precisa aceitar a origem do app: veja
`mercador.api.origens-permitidas` no `application.yml`.

## Organizacao

    lib/
      dominio/        regras e contratos. Dart puro: nao importa Flutter,
                      nem http, nem geolocator.
      dados/          implementacoes dos contratos do dominio (HTTP, GPS).
      apresentacao/   tema, estado e telas.
      app/            composicao (quem instancia quem) e rotas.
      core/           tipos compartilhados: Resultado, erros, cliente HTTP.

A seta de dependencia aponta sempre para dentro: `apresentacao` e `dados`
conhecem `dominio`; `dominio` nao conhece ninguem. Trocar HTTP por outro
transporte, ou geolocator por outro plugin, nao toca em nenhuma regra.

## Decisoes

- **O app nao envia pesos.** O corpo de `/api/recomendacoes` aceita `pesos`,
  mas o cliente omite o campo de proposito: os pesos sao uma escolha
  metodologica do servidor. O app le os pesos que voltam na resposta e os
  exibe, para que o ranking nao pareca arbitrario.
- **A localizacao nunca e gravada** (ADR-008). Ela vive num campo privado do
  controlador, vai na requisicao e some quando o controlador e descartado.
  Nao ha `shared_preferences`, nao ha arquivo, nao ha log.
- **O cliente nao faz aritmetica de dinheiro.** Os totais chegam prontos do
  servidor, que usa `BigDecimal`. Aqui o valor so e formatado.

## Antes da primeira execucao

O projeto tem `lib/`, `test/` e `pubspec.yaml`, mas nao os diretorios de
plataforma. Gere-os sem tocar no codigo:

    cd "D:\Programas\TCC Final\mercador-app"
    flutter create --platforms=web,android --project-name mercador_app .
    flutter pub get
    flutter test

`flutter create` so cria o que falta; arquivos existentes ficam como estao.

### Android

Em `android/app/src/main/AndroidManifest.xml`, acima de `<application>`:

    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>

E, **so para desenvolvimento**, no `<application>`:

    android:usesCleartextTraffic="true"

Sem isso o Android bloqueia HTTP em claro e a chamada a 10.0.2.2 falha sem
mensagem clara. Em producao a API tem de estar em HTTPS e a linha sai.

### iOS

Precisa de macOS para compilar. Quando chegar a vez, `NSLocationWhenInUseUsageDescription`
entra no `Info.plist` com o texto que o usuario vai ler ao conceder acesso.

## O que ainda nao existe

- **CEP como origem.** A tela de localizacao so oferece o GPS. Converter CEP em
  coordenada exige um servico de geocodificacao; o ViaCEP devolve o endereco,
  nao a latitude. Entra quando essa decisao for tomada.
- **Detalhe item a item da cesta.** `MercadoRecomendado` traz o total, a
  distancia, a completude e as contribuicoes, mas nao os precos por produto.
  A tela de detalhe mostra o que existe em vez de inventar a tabela. Para ter
  o desdobramento, o backend precisa devolver os itens avaliados.
- **Bairro do mercado.** A resposta traz `cnpj` e `nome`; o bairro esta no
  banco e nao e serializado.
- **Rota por rua.** A distancia e em linha reta ate o OSRM entrar (ADR-009).
