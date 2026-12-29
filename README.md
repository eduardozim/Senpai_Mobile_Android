# SenpAI Mobile Companion 🥋

Aplicativo mobile desenvolvido em **Flutter** com integração nativa **Android Kotlin** para transmissão de vídeo RTSP em tempo real com aceleração de hardware.

---

## 🎨 Design e Tema

* **Estilo Monocromático**: Cores em tons de preto, branco e cinza escuro para uma interface minimalista e elegante.
* **Marca d'Água**: Padrão de fundo em ladrilho repetido (`assets/mon-bunbukan.png`) com opacidade sutil (0.03 a 0.05).
* **Tela Inicial (`WelcomePage`)**:
  * Apresenta o Kanji `先輩` (Senpai).
  * Botão "ENTRAR" que navega para o menu principal.
* **Menu Principal (`MenuPage`)**:
  * Botão de Logout no cabeçalho.
  * Cartão **Preparação Física** para fichas e sessões de musculação complementar ao Kendo.
  * Cartão **Timer de Treino** (Tabata) para o timer de treino intervalado.
  * Cartão **SenpAI Camera** para abrir a câmera RTSP nativa.
  * Cartão de **Configurações**: Conta SenpAI, Relógio e saúde, e exportar ou importar os dados da Preparação Física.

---

## 📹 SenpAI Camera (Transmissão RTSP Nativa)

### Arquitetura Nativa no Android

Em dispositivos de alta performance como o **Motorola Edge 50 Pro**, servidores puramente em Dart / HTTP MJPEG apresentavam limitações no ecossistema Camera2 (`Unsupported set of inputs/outputs provided` e `Previous capture has not returned yet`).

A solução utiliza uma **Activity Nativa dedicada (`RtspCameraActivity.kt`)** invocada via `MethodChannel` Flutter (`com.senpai.senpaimobile/rtsp` -> `openRtspCamera`).

### Características Técnicas

* **Codificação de Vídeo**: H.264 Baseline, sem quadros B (1280x720 @ 30 FPS com o celular deitado, 720x1280 em pé), com aceleração de hardware via GPU.
* **Sem áudio**: o app não usa nem pede o microfone.
* **Preview em Tempo Real**: `OpenGlView` com aceleração OpenGL ES.
* **Servidor e Relay RTSP 1.0**:
  * Escuta na porta padrão **8554**.
  * Código em `RtspServer.kt`, sem dependência do Android; testes em `android/app/src/test/` (`cd android && ./gradlew :app:testDebugUnitTest`).
  * Sem usuário e senha: qualquer aparelho na mesma rede pode assistir enquanto a câmera transmite. Use só numa rede de confiança.
  * Só o próprio aparelho publica vídeo (`ANNOUNCE`, `RECORD` e quadros).
  * `DESCRIBE` responde `503` até o codificador anunciar o vídeo; o SDP leva os parâmetros reais (SPS/PPS).
  * Só TCP (RTP intercalado): pedido de UDP recebe `461`, e os canais seguem o `SETUP` de cada cliente.
  * Repassa os pacotes RTP a clientes como VLC, MediaMTX, OBS ou gravadores NVR. Parar a transmissão fecha todas as conexões.
* **Pausa ao sair da tela** (trocar de app ou bloquear o aparelho):
  * A câmera e o codificador param, quem assiste é desconectado e a tela mostra **PAUSADA: VOLTE AO APP**. O app nunca filma em segundo plano.
  * Ao voltar, a transmissão recomeça sozinha na mesma porta. O endereço só muda se o IP do celular mudar.
  * Na pausa, `DESCRIBE` recebe `503`. Numa pausa longa o Android pode congelar o app, e o cliente recebe tempo esgotado: quem reconecta deve tratar os dois casos.
  * Se a câmera não voltar (ocupada, bloqueada ou sem permissão), a transmissão é encerrada com um aviso.
  * Só o botão de parar ou fechar a tela da câmera encerra o servidor.
* **Celular na conta SenpAI** (opcional):
  * Com a conta aberta em **Configurações > Conta SenpAI**, ligar a câmera anuncia este celular ao Senpai-MS, para a luta ao vivo usá-lo sem digitar IP e porta. O cartão na tela mostra a situação.
  * O anúncio leva nome, estado, IP e porta. Ele é renovado enquanto a câmera está ligada, acompanha a pausa e a troca de Wi-Fi e é retirado ao parar.
  * O nome é editável em **Configurações > Nome deste celular**; o padrão é o modelo do aparelho.
  * Sem conta ou sem servidor, a câmera funciona igual pelo endereço abaixo.
* **URL de Conexão na Rede Local**:
  ```text
  rtsp://<IP-DO-CELULAR>:8554/live
  ```

### Controles e Interface Otimizados

* **Ícone Play / Stop (200x200px)**: Inicia ou encerra a transmissão RTSP.
* **Girar Tela (140x140px)**: Antes do Play, a tela acompanha o celular sozinha. Transmitindo, a posição fica travada: vire o celular e toque no botão para o vídeo recomeçar na posição nova (quem assiste é desconectado).
* **Lanterna / Flash (140x140px)**: Liga ou desliga o LED da câmera. O ícone fica bambu com o LED ligado, e a pausa apaga o LED.
* **Trocar Câmera (110x110px)**: Alterna entre a câmera traseira e frontal.
* **Fechar (110x110px)**: Retorna ao menu do aplicativo Flutter.
* **Cópia do Link**: Toque no endereço RTSP para copiar a URL.

---

## ⏱️ Tabata (Timer Intervalado)

* **Configuração (`TabataPage`)**: preparação, trabalho, descanso, rounds, séries e intervalo entre séries. O padrão é o protocolo clássico (10s de preparo + 20s / 10s x 8 = 4min10s).
* **Configuração salva**: cada ajuste é gravado na hora (`shared_preferences`), e a tela reabre com a última configuração usada.
* **Perfis de configuração** (ícone de marcadores na AppBar):
  * Salvar a configuração atual com um nome. Se o nome já existir, o app pergunta se quer substituir.
  * Tocar num perfil aplica a configuração dele. Cada perfil tem as opções Renomear, Atualizar com a configuração atual e Excluir.
  * O perfil ativo aparece abaixo da AppBar, com "(modificado)" quando os valores mudam.
* **Execução (`TabataTimerPage`)**:
  * Cores por fase: trabalho (preto), descanso (branco), preparação (cinza claro), intervalo entre séries (cinza escuro).
  * Bipe longo no início de cada fase, bipes curtos em 3-2-1 e vibração junto.
  * Pausar / continuar, pular fase e voltar fase. A tela permanece acesa (`wakelock_plus`).
  * Sair no meio do treino pede confirmação.
* **Som nativo**: `ToneGenerator` do Android via `MethodChannel` (`com.senpai.senpaimobile/sound` -> `beep`), sem dependências extras.
* **Código**: modelo em `lib/tabata/tabata_config.dart`, persistência em `lib/tabata/tabata_storage.dart`; testes em `test/tabata_*_test.dart`.

---

## 🏋️ Preparação Física (em desenvolvimento)

Acompanhamento de musculação e condicionamento complementar ao Kendo. Já disponível: catálogo de exercícios, fichas, agenda com repetição semanal, execução da sessão em checklist com timer de descanso (F1); sugestões de progressão, registro de dor, painel de evolução, backup JSON, planilha CSV e importação (F2); perfil do kendoca, agenda de keiko e shiai, modelos prontos por foco, semana de shiai, testes de desempenho, linha do tempo e leitura de ficha impressa pela câmera, com bi-set e tri-set (F3); conta SenpAI com MFA, montar e ler ficha com IA e backup na nuvem pelo Senpai-MS (F4-A, aguardando o lado do servidor). Planejado: wearables.

* **Entrada no app**: exige a conta SenpAI, com e-mail, senha e código MFA. O primeiro login precisa do servidor.
  * Até 15 min sem uso, o app abre direto; de 15 min a 1 h, pede a senha; depois de 1 h, senha e MFA. Vale também com o app fechado.
  * Na Preparação Física, com o celular confiável ligado, de 15 min a 1 h basta a digital, sem a senha. Se o app foi fechado nela há menos de 1 h, abre de volta nela.
  * Com treino em andamento ou no Timer de Treino, o bloqueio espera (até 3 h sem toque), e a tela fica acesa. Com a câmera transmitindo, espera até parar.
  * Sem servidor, a senha é conferida no celular. Se passou de 1 h, a conta fica desconectada até o MFA em Configurações > Conta SenpAI.
  * Celular confiável (opcional, Android 11 ou mais novo): a digital no lugar do código MFA, junto com a senha. O código volta a cada 30 dias.
  * O celular guarda os dados de uma conta só. "Usar outra conta" apaga os dados locais, com confirmação.
  * É uma tranca da tela: os dados do banco local não são cifrados por ela.
* **Conta SenpAI e servidor**: o app fala só com a API do Senpai-MS ([contrato](docs/preparacao-fisica/CONTRATO_SENPAI_MS.md)). O ambiente e o endereço vêm do build; em `dev` e `test` o endereço também pode ser trocado no app, em Configurações > Conta SenpAI. `http://` só funciona no build de depuração; em homologação e prod, só `https://`.

  ```bash
  flutter run                                   # dev: endereço configurado no app (ex.: http://192.168.0.10:8080)
  flutter build apk --release --split-per-abi --dart-define=SENPAI_AMBIENTE=prod --dart-define=SENPAI_URL=https://api.exemplo
  ```

* **Código**: telas em `lib/pages/treino/`, modelos e banco (drift) em `lib/treino/`. Depois de alterar `lib/treino/dados/banco.dart`, rode `dart run build_runner build`.

* **Plano**: [docs/preparacao-fisica/PLANO.md](docs/preparacao-fisica/PLANO.md)
* **Acompanhamento da evolução**: [docs/preparacao-fisica/ACOMPANHAMENTO.md](docs/preparacao-fisica/ACOMPANHAMENTO.md)

---

## ⚙️ Configuração de Build e Dependências

* **SDK Android**:
  * `compileSdk = 37`
  * `targetSdk = 37`
* **Repositório JitPack**: Configurado no `android/settings.gradle.kts` e `android/build.gradle.kts` (`https://jitpack.io`).
* **Biblioteca Nativa**: PedroSG94 RootEncoder (`com.github.pedroSG94.RootEncoder:library:2.4.3`, `:encoder:2.4.3`, `:rtsp:2.4.3`).
* **Permissões Declaradas (`AndroidManifest.xml`)**:
  * `android.permission.CAMERA`
  * `android.permission.INTERNET`
  * `android.permission.ACCESS_WIFI_STATE`
  * `android.permission.WAKE_LOCK`

### Gerar o APK para instalar

Gere um APK por arquitetura: a leitura de ficha impressa (ML Kit) traz uma biblioteca nativa de cerca de 11 MB por arquitetura, e o APK universal leva todas (cerca de 52 MB).

```bash
flutter build apk --release --split-per-abi
```

Os arquivos ficam em `build/app/outputs/flutter-apk/`:

| Arquivo | Para quê | Tamanho aproximado |
|---|---|---|
| `app-arm64-v8a-release.apk` | Quase todos os celulares atuais | 34 MB |
| `app-armeabi-v7a-release.apk` | Celulares antigos de 32 bits | 28 MB |
| `app-x86_64-release.apk` | Emulador | 36 MB |

---

## 🚀 Como Conectar no VLC Media Player

1. Abra o aplicativo no dispositivo Android e acesse o menu.
2. Toque na opção **SenpAI Camera**.
3. Toque no botão **Play** central para ativar o servidor RTSP (o status mudará para **SERVIDOR RTSP ATIVO**).
4. No computador (conectado à mesma rede Wi-Fi), abra o **VLC Media Player**.
5. Vá em `Mídia` -> `Abrir Transmissão de Rede` (Ctrl + N).
6. Digite a URL exibida no aplicativo, por exemplo:
   ```text
   rtsp://192.168.100.171:8554/live
   ```
   Não há usuário nem senha.
7. Clique em **Reproduzir**.
