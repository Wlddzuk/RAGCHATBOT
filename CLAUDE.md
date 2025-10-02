# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

A Retrieval-Augmented Generation (RAG) system for querying course materials. Uses ChromaDB for vector storage, Anthropic's Claude (with tool calling) for AI responses, and FastAPI for the backend with a vanilla HTML/CSS/JS frontend.

## Development Commands

### Running the Application
```bash
# Quick start (preferred)
./run.sh

# Manual start
cd backend && uv run uvicorn app:app --reload --port 8000
```

The application serves at:
- Web interface: http://localhost:8000
- API docs: http://localhost:8000/docs

### Dependencies
```bash
# Install all dependencies
uv sync
```

### Environment Setup
Create `.env` in root with:
```
ANTHROPIC_API_KEY=your_key_here
```

## Architecture

### Core RAG Pipeline

The system follows this flow for queries:

1. **RAGSystem** (`rag_system.py`) - Main orchestrator that coordinates all components
2. **AI Generator** (`ai_generator.py`) - Claude API integration with tool calling support
3. **CourseSearchTool** (`search_tools.py`) - Tool used by Claude to search course content
4. **VectorStore** (`vector_store.py`) - ChromaDB wrapper for semantic search
5. **SessionManager** (`session_manager.py`) - Conversation history management

### Key Design Patterns

**Tool-Based Search Architecture**: The system uses Anthropic's tool calling feature instead of traditional RAG context injection. Claude decides when to search using `search_course_content` tool, making the system more intelligent about when retrieval is needed.

**Two-Collection Vector Store**:
- `course_catalog` - Course metadata (titles, instructors, links) for course name resolution
- `course_content` - Actual chunked course material for content search

The search flow is: user query → course name resolution (fuzzy match via vector search) → content search (with optional course/lesson filters).

**Document Structure**: Course documents follow a specific format (see `docs/` for examples):
```
Course Title: [title]
Course Link: [url]
Course Instructor: [name]

Lesson N: [lesson title]
Lesson Link: [url]
[lesson content...]
```

### Component Responsibilities

- **DocumentProcessor** (`document_processor.py`): Parses course documents, extracts metadata, chunks text with overlap (configured via `CHUNK_SIZE` and `CHUNK_OVERLAP` in `config.py`)

- **VectorStore** (`vector_store.py`):
  - `search()` - Unified search interface with course name fuzzy matching
  - `_resolve_course_name()` - Uses vector similarity to match partial course names
  - Supports filtering by course title and/or lesson number

- **AIGenerator** (`ai_generator.py`):
  - Uses Claude with temperature=0 for consistency
  - Implements tool execution loop for multi-step searches
  - System prompt emphasizes brevity and direct answers

- **Models** (`models.py`): Pydantic models for `Course`, `Lesson`, and `CourseChunk`

### Configuration

All settings in `backend/config.py`:
- Model: `claude-sonnet-4-20250514`
- Embedding: `all-MiniLM-L6-v2` (sentence-transformers)
- Chunk size: 800 chars with 100 char overlap
- Max search results: 5
- Conversation history: 2 message pairs

### Data Flow on Startup

`app.py` startup event → loads `../docs` folder → `rag_system.add_course_folder()` → processes each `.txt`/`.pdf`/`.docx` → creates Course objects + chunks → stores in ChromaDB (skips duplicates based on course title).

### Frontend Integration

Frontend (`frontend/index.html`, `script.js`) communicates via:
- `POST /api/query` - Send question, receive answer + sources + session_id
- `GET /api/courses` - Get course catalog stats

Session IDs maintain conversation context across queries.

## Adding Course Materials

Place `.txt`, `.pdf`, or `.docx` files in `docs/` directory following the document format. Files are auto-loaded on server startup. Use `clear_existing=True` in `add_course_folder()` to rebuild the entire vector database.
- Always use uv to run the server; do not use pip directly.
- Make sure to use uv.lock to manage all dependencies.
- Use uv  to run Python files