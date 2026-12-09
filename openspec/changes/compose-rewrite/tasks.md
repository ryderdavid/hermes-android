# Tasks

Epic `hmy-ip8t`; close beads with "spec: compose-rewrite".

## 1. Foundation (hmy-ip8t.1)
- [x] 1.1 Gradle project, version catalog, wrapper, signing hook, resources and icon
- [x] 1.2 Theme: dynamic/seeded schemes, pure black, Google Sans Flex type scale, shapes, motion
- [x] 1.3 Shared components: segmented list groups, loading and empty states

## 2. Data (hmy-ip8t.2)
- [x] 2.1 Connection model, URL derivation, Keystore-sealed secrets, DataStore repository
- [x] 2.2 Gateway REST and dashboard REST clients
- [x] 2.3 Gateway socket (ticket, handshake, heartbeat, reconnect, server requests)
- [x] 2.4 Socket and SSE chat transports, event mapping, history mapping, chat controller
- [ ] 2.5 Unit tests for URL parsing, event mapping, history mapping and the controller

## 3. Shell (hmy-ip8t.3)
- [ ] 3.1 Navigation 3 back stack, NavigationSuiteScaffold, list-detail on wide windows
- [ ] 3.2 Welcome, add/edit server with verification, servers list

## 4. Chat (hmy-ip8t.4)
- [ ] 4.1 Transcript: messages, markdown and code, reasoning, tool rows and detail sheet
- [ ] 4.2 Request cards: approval, clarify, secret
- [ ] 4.3 Composer: send/stop, attachments, model sheet; header with title and context

## 5. Screens (hmy-ip8t.5)
- [ ] 5.1 Home digest, Chats (search, rename, delete), Projects
- [ ] 5.2 Cron (list, add, edit, pause, run, delete), Skills, Memory, Keys
- [ ] 5.3 Settings, Appearance, About

## 6. Android (hmy-ip8t.6)
- [ ] 6.1 Notifications with approval actions; keep-alive service
- [ ] 6.2 Share target and launcher shortcut

## 7. Release (hmy-ip8t.7)
- [ ] 7.1 Lint/tests green, signed arm64 release APK, tag
