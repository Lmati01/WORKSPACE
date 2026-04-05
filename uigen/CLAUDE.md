# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Development
npm run dev          # Start dev server with Turbopack (uses node-compat.cjs shim)
npm run build        # Production build
npm run start        # Start production server
npm run lint         # ESLint check

# Testing
npm run test         # Run all tests with Vitest
npx vitest run path/to/test.ts  # Run a single test file
npx vitest --reporter=verbose   # Run with detailed output

# Database
npm run setup        # Initial setup: install + prisma generate + prisma migrate dev
npm run db:reset     # Reset database (destructive)
npx prisma studio    # Open Prisma DB browser
npx prisma migrate dev --name <name>  # Create a new migration
```

Set `ANTHROPIC_API_KEY` in `.env` to use real Claude API. Without it, the app falls back to a mock provider that generates static placeholder code.

## Architecture

UIGen is an AI-powered React component generator. Users describe a UI component in chat; Claude generates/edits files in a virtual file system; the result is rendered live in a sandboxed iframe.

### Data Flow

1. User sends a message via `ChatContext`
2. `POST /api/chat` streams a response using Vercel AI SDK's `streamText()` with Claude
3. Claude calls `str_replace_editor` (edit/create files) and `file_manager` (rename/delete) tools
4. Tool calls execute against `FileSystemContext` (in-memory virtual FS)
5. `PreviewFrame` detects file changes, transpiles JSX with Babel Standalone, and renders in an iframe using blob URLs + an import map pointing to esm.sh for npm packages
6. If the user is authenticated, the file system serializes to JSON and saves to `project.data` in SQLite

### Key Abstractions

**VirtualFileSystem** (`src/lib/file-system.ts`): In-memory file tree with `str_replace`, `create_file`, `delete_file`, `rename_file`, and `insert` operations. Serializable to/from JSON for DB persistence.

**JSX Transformer** (`src/lib/transform/jsx-transformer.ts`): Compiles `.jsx`/`.tsx` files client-side via Babel Standalone. Rewrites imports — local paths get blob URLs, npm packages route through esm.sh CDN. Entry point detection order: `App.jsx → App.tsx → index.jsx → index.tsx → first .jsx/.tsx`.

**AI Tools** (`src/lib/tools/`): `str_replace_editor` and `file_manager` are defined as Vercel AI SDK tool definitions. They execute via `onToolCall` callbacks in the chat API route, mutating the virtual FS.

**Provider** (`src/lib/provider.ts`): Returns `claude-haiku-4-5` via `@ai-sdk/anthropic` if `ANTHROPIC_API_KEY` is set, otherwise a `MockLanguageModel`.

**Authentication** (`src/lib/auth.ts`): JWT cookies (7-day), bcrypt hashing. Middleware at `src/middleware.ts` protects `/[projectId]` routes. Anonymous users can use the app without signing in (tracked via `anon-work-tracker.ts`).

### UI Layout

The main workspace (`src/app/main-content.tsx`) uses `react-resizable-panels`:
- **Left panel (35%)**: `ChatInterface` with `MessageList` + `MessageInput`
- **Right panel (65%)**: Tab switcher between `PreviewFrame` (live render) and a nested panel with `FileTree` + `CodeEditor` (Monaco)

### State Management

React Context only — no Redux/Zustand:
- `ChatContext` (`src/lib/contexts/chat-context.tsx`): messages, input, streaming status
- `FileSystemContext` (`src/lib/contexts/file-system-context.tsx`): virtual FS state, selected file, refresh triggers

### Database Schema

SQLite via Prisma. Two models:
- `User`: id, email, passwordHash, createdAt; has many Projects (cascade delete)
- `Project`: id, userId, name, messages (JSON), data (JSON — serialized VirtualFileSystem)

### Path Aliases

`@/*` maps to `src/*` (configured in `tsconfig.json`).
