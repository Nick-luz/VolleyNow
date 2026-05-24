# 🔐 Configuração de Variáveis de Ambiente (Firebase)

Este projeto usa um arquivo `.env` para armazenar credenciais sensíveis do Firebase de forma segura.

## ⚙️ Como Funciona

1. **Arquivo `.env`** → Contém suas credenciais reais (ignorado no Git) ✅ Seguro
2. **Arquivo `.env.example`** → Template para referência (commitado no Git)
3. **`firebase_options.dart`** → Lê as credenciais do `.env` via `flutter_dotenv`
4. **`.gitignore`** → Impede commits do arquivo `.env`

## 🚀 Setup Inicial

### 1️⃣ Faça `pub get` para instalar a dependência
```bash
flutter pub get
```

### 2️⃣ Arquivo `.env` já foi criado com suas chaves
O arquivo `.env` já está na raiz do projeto com suas credenciais atuais. Ele está seguro porque:
- ✅ Está no `.gitignore` (nunca será commitado)
- ✅ Não aparece no histórico do Git
- ✅ Fica apenas na sua máquina

### 3️⃣ Execute o projeto normalmente
```bash
flutter run
```

Pronto! As credenciais são carregadas do `.env` automaticamente.

## 📝 Estrutura

```
projeto/
├── .env                 # ⚠️ Suas credenciais (ignorado no Git) - NÃO COMITE
├── .env.example         # 📋 Template de referência (commitado)
├── pubspec.yaml         # Inclui flutter_dotenv
├── lib/
│   ├── main.dart        # Carrega .env no início
│   └── core/config/
│       └── firebase_options.dart  # Lê variáveis do .env
└── .gitignore           # Ignora .env
```

## 🔑 Variáveis Disponíveis

### Firebase Web
- `FIREBASE_WEB_API_KEY`
- `FIREBASE_WEB_AUTH_DOMAIN`
- `FIREBASE_WEB_PROJECT_ID`
- `FIREBASE_WEB_STORAGE_BUCKET`
- `FIREBASE_WEB_MESSAGING_SENDER_ID`
- `FIREBASE_WEB_APP_ID`
- `FIREBASE_WEB_MEASUREMENT_ID`

### Firebase Android
- `FIREBASE_ANDROID_API_KEY`
- `FIREBASE_ANDROID_APP_ID`
- `FIREBASE_ANDROID_MESSAGING_SENDER_ID`
- `FIREBASE_ANDROID_PROJECT_ID`
- `FIREBASE_ANDROID_STORAGE_BUCKET`

## 👥 Para Novos Desenvolvedores

1. Clone o repositório
2. Receba o arquivo `.env` do seu líder de projeto (via Slack, email, etc)
3. Coloque na raiz do projeto
4. Execute `flutter pub get`
5. Execute `flutter run`

**NÃO** copie as credenciais de `.env.example` - elas estão vazias!

## 🛡️ Checklist de Segurança

- ✅ `.env` está no `.gitignore`
- ✅ `flutter_dotenv` foi adicionado ao `pubspec.yaml`
- ✅ `main.dart` carrega o `.env` antes do Firebase
- ✅ `firebase_options.dart` lê do `.env`
- ✅ `.env.example` é um template (valores vazios)

## 🔄 Se Precisar Atualizar Credenciais

1. Vá ao Firebase Console
2. Copie as credenciais atuais
3. Atualize seu arquivo local `.env`
4. Reinicie o app

Nenhum commit necessário! 🎉

## ❓ Dúvidas Comuns

**P: Posso commitar o `.env`?**  
R: NÃO! Está no `.gitignore` por segurança.

**P: Perdi meu `.env`, como recupero?**  
R: Você precisará de um novo `.env`. Entre em contato com seu líder de projeto.

**P: Meu app diz "Could not find '.env'"?**  
R: Execute `flutter pub get` e reinicie o app.

**P: Como atualizo credenciais para um novo projeto?**  
R: Atualize as variáveis no seu `.env` local e reinicie o app.

---

**Segurança em primeiro lugar! 🔒**
