# Makefile — Chatbot TGI II
# Uso: make <comando>
# Ex.: make install && make train && make run

.PHONY: help install train run test lint format typecheck clean docker-build docker-run coverage eval

# Config
PY := python
PIP := pip
APP_DIR := .
VENV := .venv
PYTHON := $(VENV)/Scripts/python.exe
PIP_VENV := $(VENV)/Scripts/pip.exe

# Default target
help:
	@echo "Chatbot TGI II — Comandos disponíveis:"
	@echo ""
	@echo "  make install       Cria venv e instala dependências"
	@echo "  make train         Treina o modelo (gera models/classifier.joblib)"
	@echo "  make run           Roda a aplicação localmente (porta 3000)"
	@echo "  make test          Roda testes com pytest"
	@echo "  make coverage      Roda testes com relatório de cobertura HTML"
	@echo "  make eval          Avalia modelos (LogReg, NB, SVM, LogReg híbrido)"
	@echo "  make lint          Roda ruff (lint)"
	@echo "  make format        Formata com black + ruff"
	@echo "  make typecheck     Verifica tipos com mypy"
	@echo "  make check         Roda lint + format + typecheck + test"
	@echo "  make clean         Remove arquivos gerados (modelo, cache, coverage)"
	@echo "  make docker-build  Builda imagem Docker"
	@echo "  make docker-run    Roda container Docker localmente"
	@echo ""

# --- Setup ---
install: $(VENV)/.installed

$(VENV)/.installed: pyproject.toml
	@echo "🔧 Criando virtualenv e instalando dependências..."
	@$(PY) -m venv $(VENV)
	@$(PIP_VENV) install --upgrade pip
	@$(PIP_VENV) install -e ".[dev]"
	@touch $(VENV)/.installed

# --- Treinamento ---
train: install
	@echo "🧠 Treinando modelo TF-IDF híbrido + LogReg..."
	@$(PYTHON) train.py

# --- Execução ---
run: install
	@echo "🚀 Iniciando servidor em http://localhost:3000"
	@echo "   (Ctrl+C para parar)"
	@cp -n .env.example .env 2>/dev/null || true
	@$(PYTHON) app.py

# --- Testes ---
test: install
	@echo "🧪 Rodando testes..."
	@$(PYTHON) -m pytest -q

coverage: install
	@echo "📊 Rodando testes com cobertura..."
	@$(PYTHON) -m pytest --cov=app --cov=nlp --cov-report=html --cov-report=term-missing
	@echo "📄 Relatório HTML em htmlcov/index.html"

eval: install
	@echo "📈 Avaliando classificadores (validação cruzada estratificada)..."
	@$(PYTHON) evaluate.py

# --- Qualidade de código ---
lint: install
	@echo "🔍 Lint com ruff..."
	@$(PYTHON) -m ruff check .

format: install
	@echo "✨ Formatando com black + ruff..."
	@$(PYTHON) -m black .
	@$(PYTHON) -m ruff check --fix .

typecheck: install
	@echo "🔎 Verificação de tipos com mypy..."
	@$(PYTHON) -m mypy app.py nlp/ train.py evaluate.py

check: lint format typecheck test
	@echo "✅ Todos os checks passaram!"

# --- Docker ---
docker-build:
	@echo "🐳 Buildando imagem Docker..."
	@docker build -t chatbot-tgi-ii:latest .

docker-run: docker-build
	@echo "🐳 Rodando container na porta 3000..."
	@docker run --rm -p 3000:3000 \
		-e SECRET_KEY=$$(openssl rand -hex 32) \
		-e ADMIN_PANEL_TOKEN=admin \
		-e APP_ENV=production \
		-e COOKIE_SECURE=0 \
		chatbot-tgi-ii:latest

# --- Limpeza ---
clean:
	@echo "🧹 Limpando arquivos gerados..."
	@rm -rf $(VENV)
	@rm -f models/classifier.joblib
	@rm -f database/question_logs.jsonl
	@rm -rf .pytest_cache
	@rm -rf htmlcov
	@rm -rf .coverage
	@rm -rf __pycache__
	@rm -rf nlp/__pycache__
	@rm -rf tests/__pycache__
	@find . -name "*.pyc" -delete
	@find . -name "*.pyo" -delete
	@find . -name "*~" -delete

# --- Atalhos úteis ---
dev: install train run

ci: check eval
	@echo "🎉 Pipeline local completo OK!"

# --- Variáveis para Windows/PowerShell ---
ifeq ($(OS),Windows_NT)
SHELL := cmd.exe
PY := python
PIP := pip
VENV := .venv
PYTHON := $(VENV)\Scripts\python.exe
PIP_VENV := $(VENV)\Scripts\pip.exe
endif