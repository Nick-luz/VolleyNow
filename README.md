# VolleyNow 🏐

Um aplicativo Flutter multiplataforma para gerenciamento de times de voleibol. Permite criar grupos, organizarevento/partidas, gerar times automaticamente e gerenciar participantes.

## 📱 Plataformas Suportadas

- ✅ **Android**
- ✅ **Web** (Chrome, Edge, Firefox)
- 🔄 **iOS** (configuração pendente)

## 🚀 Funcionalidades Principais

- **Autenticação Multi-plataforma**
  - Email/Senha
  - Google Sign-in
  - Facebook Login
  - Apple Sign-in

- **Gerenciamento de Grupos**
  - Criar grupos/times
  - Convidar membros
  - Definir níveis de habilidade
  - Designar administradores

- **Gestão de Eventos**
  - Criar partidas/eventos
  - Sistema de RSVP (Confirmar/Declinar)
  - Votação de datas
  - Registro de resultados com fotos

- **Geração de Times**
  - Algoritmo automático baseado em habilidades
  - Propostas de times balanceados
  - Histórico de partidas

- **Notificações**
  - Push notifications em tempo real
  - Lembretes de eventos

## 📋 Pré-requisitos

- Flutter 3.0+ ([Instalar Flutter](https://flutter.dev/docs/get-started/install))
- Dart 3.0+
- Node.js 14+ (para Firebase CLI)
- Conta Firebase

## 🔧 Instalação

### 1. Clone o repositório
```bash
git clone https://github.com/seu-usuario/VolleyNow.git
cd VolleyNow
```

### 2. Instale as dependências
```bash
flutter pub get
```

### 3. Configure Firebase

#### Para Web:
```bash
dart pub global run flutterfire_cli:flutterfire configure
```

#### Para Android:
1. Baixe `google-services.json` do Firebase Console
2. Coloque em `android/app/`

### 4. Execute o app

**Web:**
```bash
flutter run -d chrome
# ou
flutter run -d edge
```

**Android:**
```bash
flutter run -d android
```

## 📁 Estrutura do Projeto

```
lib/
├── main.dart                    # Entry point da aplicação
├── app/
│   ├── routes/                 # Roteamento e navegação
│   ├── theme/                  # Temas e estilos globais
│   └── utils/                  # Utilitários gerais
├── core/
│   ├── config/
│   │   └── firebase_options.dart # Configurações Firebase
│   └── services/
│       ├── auth_service.dart   # Lógica de autenticação
│       ├── user_service.dart   # Gerenciamento de usuários
│       └── firestore_service.dart # Operações Firestore
└── features/
    ├── auth/                   # Telas de autenticação
    ├── events/                 # Gerenciamento de eventos
    ├── groups/                 # Gerenciamento de grupos
    ├── teams/                  # Geração e visualização de times
    └── profile/                # Perfil do usuário

test/                           # Testes unitários
```

## 🏗️ Arquitetura

O projeto segue uma **arquitetura baseada em features**:

- **Features**: Módulos independentes (auth, events, groups, etc.)
- **Core Services**: Serviços compartilhados (Firebase, Auth, Firestore)
- **App Layer**: Roteamento, tema e configurações globais

### Banco de Dados (Firestore)

**Collections:**

1. **users**
   - `name` (string)
   - `email` (string)
   - `createdAt` (timestamp)
   - `fcmTokens` (array)

2. **groups**
   - `name` (string)
   - `description` (string)
   - `ownerId` (string)
   - `members` (array)
   - `admins` (array)
   - `createdAt` (timestamp)
   - `memberSkillLevels` (map)

3. **events**
   - `title` (string)
   - `location` (string)
   - `groupId` (string)
   - `invitedUids` (array)
   - `confirmedUids` (array)
   - `declinedUids` (array)
   - `createdAt` (timestamp)
   - `isPoll` (boolean)
   - `pollOptions` (array)

4. **teams**
   - Propostas geradas automaticamente
   - Histórico de times

## 🔐 Segurança Firebase

**Firestore Rules:**
```javascript
match /{document=**} {
  allow read, write: if request.auth != null;
}
```

Apenas usuários autenticados podem ler/escrever no banco de dados.

## 📦 Dependências Principais

```yaml
# Firebase
firebase_core: ^3.14.0
firebase_auth: ^5.6.0
cloud_firestore: ^5.6.9
firebase_storage: ^12.4.10
firebase_messaging: ^15.2.10

# UI
google_fonts: ^6.2.1
font_awesome_flutter: ^11.0.0
table_calendar: ^3.1.2

# Utilitários
intl: ^0.19.0
image_picker: ^1.1.2
permission_handler: ^11.3.1
share_plus: ^11.0.0
```

## 🐛 Troubleshooting

### Erro: "api-key-not-valid"
**Solução:** Verifique se a API Key em `firebase_options.dart` está correta no Firebase Console.

### Erro: Firestore offline
**Solução:** Confirme que:
1. As Firestore Rules permitem usuários autenticados
2. Você está logado na aplicação
3. A conexão de internet está ativa

### Erro: font_awesome_flutter incompatível
**Solução:** Use versão `^11.0.0` ou superior (compatível com Flutter 3.0+)

## 📱 Teste em Diferentes Plataformas

```bash
# Web
flutter run -d chrome
flutter run -d edge

# Android (Emulador)
flutter run -d emulator-5554

# Android (Dispositivo físico)
flutter devices  # Lista dispositivos
flutter run -d <device-id>
```

## 🚀 Deploy

### Web (Firebase Hosting)
```bash
firebase deploy --only hosting
```

### Android (Build APK)
```bash
flutter build apk --release
```

### Android (Build App Bundle para Play Store)
```bash
flutter build appbundle --release
```

## 🤝 Contribuindo

1. Crie uma branch para sua feature (`git checkout -b feature/AmazingFeature`)
2. Commit suas mudanças (`git commit -m 'Add some AmazingFeature'`)
3. Push para a branch (`git push origin feature/AmazingFeature`)
4. Abra um Pull Request

## 📝 Licença

Este projeto está sob a licença MIT. Veja o arquivo `LICENSE` para detalhes.

## 👨‍💻 Autor

**Seu Nome**
- GitHub: [@seu-usuario](https://github.com/seu-usuario)
- Email: seu.email@example.com

## 📞 Suporte

Para dúvidas ou sugestões, abra uma [issue](https://github.com/seu-usuario/VolleyNow/issues).

---

**Versão:** 1.0.0  
**Última atualização:** Maio de 2026
