<div align="center">

<img src="public/assets/logo_condominus.png" alt="Logo do Condôminus" width="240">

# Condôminus

**Gestão de condomínios em um só app, para síndico, morador e porteiro.**

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-DD2C00?style=for-the-badge&logo=firebase&logoColor=white)
![Node.js](https://img.shields.io/badge/Node.js_22-5FA04E?style=for-the-badge&logo=nodedotjs&logoColor=white)

[Google Play](https://play.google.com/store/apps/details?id=com.condomin.projeto_condomin) ·
[Site](https://condominus-f09cf.web.app) ·
[Funcionalidades](#funcionalidades) ·
[Arquitetura](#arquitetura) ·
[Como rodar](#como-rodar)

</div>

## O projeto

O Condôminus reúne em um aplicativo a rotina do condomínio: avisos, reservas, visitantes, encomendas, manutenções, assembleias e prestação de contas. Cada perfil vê o que precisa para o seu dia a dia, com os dados atualizados em tempo real.

Este repositório contém o app em Flutter, as Cloud Functions e o site de apresentação. O portal web do síndico é um projeto separado.

## Telas

| Início | Reservas | Visitantes | Relatórios |
|:---:|:---:|:---:|:---:|
| <img src="public/assets/home.png" alt="Tela inicial do síndico, com atalhos e resumo do dia" width="200"> | <img src="public/assets/reservas.png" alt="Lista de reservas com data, período e valor" width="200"> | <img src="public/assets/visitantes.png" alt="Lista de visitantes com filtros por tipo e status" width="200"> | <img src="public/assets/relatorios.png" alt="Relatório de correspondências com gráfico e exportação em PDF" width="200"> |

## Funcionalidades

| Área | O que o app faz |
|---|---|
| **Comunicação** | Avisos, enquetes, chat e notificações push |
| **Assembleias** | Agendamento, pauta, lista de presença e ata |
| **Reservas** | Áreas comuns por dia ou por período, com valores, prazo e multa de cancelamento |
| **Portaria** | Convites de visitantes e prestadores com validação por QR Code, e controle de correspondências |
| **Manutenção** | Corretivas e preventivas, com lembretes automáticos |
| **Convivência** | Reclamações, advertências, achados e perdidos |
| **Administração** | Moradores, documentos, financeiro, agenda do síndico, pendências e relatórios com gráficos |

### Perfis de acesso

- **Síndico:** administra os módulos, acompanha pendências e gera relatórios.
- **Morador:** reserva espaços, convida visitantes, vota em enquetes e acompanha o que é do seu interesse.
- **Porteiro:** consulta moradores, valida visitantes e registra correspondências.

Além do perfil, cada condomínio tem suas próprias permissões, que definem quais módulos aparecem, e pode usar a própria logo.

## Destaques técnicos

- **Consistência em ações simultâneas.** Votos, presenças em assembleia e entradas de visitantes usam transações do Firestore. Trocar um voto, por exemplo, ajusta os dois contadores na mesma operação.
- **Rotinas automáticas no servidor.** Funções agendadas enviam lembretes de manutenções e reservas, expiram reservas passadas e atualizam a situação do contrato de cada condomínio.
- **Push que abre a tela certa.** Ao criar uma notificação no Firestore, uma função decide pelo tipo e perfil se ela vira push. O toque leva à tela correspondente.
- **Vários condomínios por usuário.** Um mesmo perfil pode estar vinculado a mais de um condomínio, e o app só libera os que têm contrato ativo.
- **Exportação em PDF e Excel.** Nove áreas geram os dois formatos no próprio aparelho, entre elas financeiro, reservas, visitantes e manutenções.

## Arquitetura

```mermaid
flowchart LR
    App["App Flutter"] --> Auth["Firebase Auth"]
    App <-->|"tempo real"| DB[("Cloud Firestore")]
    App --> Storage["Cloud Storage"]
    DB -->|"nova notificação"| Fn["Cloud Functions"]
    Cron["Agendamentos"] --> Fn
    Fn --> DB
    Fn --> FCM["Cloud Messaging"]
    FCM -->|"push"| App
```

O código do app é dividido por funcionalidade. Em geral, cada módulo separa dados (`models`), telas (`pages`) e acesso ao Firebase (`services`).

```text
lib/
├── main.dart        # inicialização do app
├── modules/         # um diretório por funcionalidade
│   ├── reservas/
│   │   ├── models/
│   │   ├── pages/
│   │   ├── services/
│   │   └── widgets/
│   ├── visitantes/
│   └── ...
├── services/        # serviços compartilhados
└── shared/          # componentes, formatadores e responsividade
functions/           # Cloud Functions (Node.js)
public/              # site de apresentação
```

### Tecnologias

| Camada | Ferramentas |
|---|---|
| **App** | Flutter, Dart |
| **Dados e arquivos** | Cloud Firestore, Cloud Storage |
| **Autenticação e push** | Firebase Auth, Cloud Messaging, `flutter_local_notifications` |
| **Servidor** | Cloud Functions, Node.js 22 |
| **Relatórios e gráficos** | `pdf`, `excel`, `fl_chart` |
| **QR Code** | `qr_flutter`, `mobile_scanner` |

## Como rodar

Você precisa do Flutter 3.38.4 ou superior e de um projeto próprio no Firebase com Authentication (e-mail e senha), Firestore, Storage e Cloud Messaging.

```bash
git clone https://github.com/Lechandro-Developer/Condominus.git
cd Condominus
flutter pub get

# conecta o app ao seu projeto do Firebase e gera lib/firebase_options.dart
dart pub global activate flutterfire_cli
flutterfire configure

flutter run
```

Para publicar as Cloud Functions no seu projeto, com o Firebase CLI instalado:

```bash
cd functions
npm install
firebase deploy --only functions --project SEU_PROJETO
```

As regras de segurança e os índices do Firestore não fazem parte deste repositório e precisam ser configurados no seu projeto.

## Autoria

Desenvolvido por **Lechandro** ([@Lechandro-Developer](https://github.com/Lechandro-Developer)), principal autor do projeto, com participação em todo o app, das telas e regras de negócio à integração com o Firebase.

Com a colaboração de **Roger Bocianoski**.

---

Código publicado como portfólio. Todos os direitos reservados.
