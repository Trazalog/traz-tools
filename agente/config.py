"""Configuracion del orquestador, toda por variables de entorno.

Nada de esto se hardcodea: el modelo de LLM, el de embeddings y las URLs
cambian por ambiente. Ver .env.example para la lista completa con explicaciones.
"""
from __future__ import annotations

import os
from dataclasses import dataclass, field
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent


def _env(nombre: str, defecto: str | None = None, *, requerida: bool = False) -> str:
    valor = os.environ.get(nombre, defecto)
    if requerida and not valor:
        raise RuntimeError(
            f"Falta la variable de entorno {nombre}. Ver .env.example."
        )
    return valor or ""


def _env_int(nombre: str, defecto: int) -> int:
    try:
        return int(os.environ.get(nombre, defecto))
    except ValueError:
        return defecto


def _env_float(nombre: str, defecto: float) -> float:
    try:
        return float(os.environ.get(nombre, defecto))
    except ValueError:
        return defecto


@dataclass(frozen=True)
class Config:
    # --- Base de datos del agente (la vectorial, NO la productiva) ----------
    db_host: str = field(default_factory=lambda: _env("AGENTE_DB_HOST", "127.0.0.1"))
    db_port: int = field(default_factory=lambda: _env_int("AGENTE_DB_PORT", 5432))
    db_name: str = field(default_factory=lambda: _env("AGENTE_DB_NAME", "agente_minero"))
    db_user: str = field(default_factory=lambda: _env("AGENTE_DB_USER", "agente_orq"))
    db_password: str = field(default_factory=lambda: _env("AGENTE_DB_PASSWORD"))
    # Usuario de base con el rol agente_curador. Solo lo usan los recursos de
    # curaduria de la consola de Trazalog, y solo si el permiso dice "Curador
    # Trazalog" (cambio a ADR-A4, 2026-12-02). Vacio = no se puede aprobar
    # desde la consola (la curaduria responde 503).
    db_curador_user: str = field(default_factory=lambda: _env("AGENTE_DB_CURADOR_USER", ""))
    db_curador_password: str = field(default_factory=lambda: _env("AGENTE_DB_CURADOR_PASSWORD", ""))

    # --- Consola de Trazalog (Faustino y la curaduria) -----------------------
    # La empresa con la que entran los expertos y curadores de Trazalog. En
    # DEV es "INTERNA", la 9000.
    empresa_trazalog: int = field(default_factory=lambda: _env_int("AGENTE_EMPRESA_TRAZALOG", 9000))

    # --- Entrevista inicial obligatoria (D-107) ------------------------------
    # Desde que numero de empresa la entrevista inicial de Kuntur es obligatoria:
    # el administrador no puede usar Tools hasta hacerla. Las empresas con un
    # numero menor (las que ya existian al desplegar) no se bloquean: Kuntur se
    # la propone hasta que la hagan. 0 = no es obligatoria para nadie.
    # Al desplegar en produccion va el proximo numero de empresa (ver el plan).
    entrevista_obligatoria_desde: int = field(
        default_factory=lambda: _env_int("AGENTE_ENTREVISTA_OBLIGATORIA_DESDE", 0))

    # --- OpenRouter (ADR-A1: unico proveedor de LLM) ------------------------
    openrouter_base_url: str = field(
        default_factory=lambda: _env("OPENROUTER_BASE_URL", "https://openrouter.ai/api/v1")
    )
    openrouter_api_key: str = field(default_factory=lambda: _env("OPENROUTER_API_KEY"))
    # El modelo de cada tipo de tarea, con sus respaldos, sale de la lista
    # agente/modelos-ia.toml (AGENTE-MODELOS-01, doc/agente/modelos-ia.md).
    # AGENTE_MODELO, si se setea, la pisa: ese modelo para todo, sin respaldos.
    modelo: str = field(default_factory=lambda: _env("AGENTE_MODELO", ""))
    modelos_ia: Path = field(default_factory=lambda: Path(
        _env("AGENTE_MODELOS_IA", str(Path(__file__).with_name("modelos-ia.toml")))))
    # OJO: OpenRouter NO lista sus modelos de embeddings en /models, pero sí los
    # sirve. Hoy solo están los de OpenAI: text-embedding-3-small y -large.
    # cohere/embed-multilingual-v3.0 NO existe ahí, aunque el nombre suene
    # plausible -- verificado contra la API el 2026-09-03.
    modelo_embeddings: str = field(
        default_factory=lambda: _env("AGENTE_MODELO_EMBEDDINGS", "nvidia/nemotron-3.5-embed-1b:free")
    )
    # Tiene que coincidir con la dimension del DDL (vector(1024) en db/agente).
    dim_embeddings: int = field(default_factory=lambda: _env_int("AGENTE_DIM_EMBEDDINGS", 1024))
    temperatura: float = field(default_factory=lambda: _env_float("AGENTE_TEMPERATURA", 0.2))
    max_tokens: int = field(default_factory=lambda: _env_int("AGENTE_MAX_TOKENS", 4000))

    # --- MCP ----------------------------------------------------------------
    # "apim" = camino real: JSON-RPC MCP contra el gateway, con el Bearer del
    #          usuario tal cual llega (el APIM ya lo valido).
    # "mi"   = camino de desarrollo: REST directo al MI con X-JWT-Assertion,
    #          para poder trabajar sin un APIM levantado.
    mcp_modo: str = field(default_factory=lambda: _env("AGENTE_MCP_MODO", "apim"))
    mcp_url: str = field(
        default_factory=lambda: _env("AGENTE_MCP_URL", "http://localhost:8290/tools/mcp/mcp")
    )
    mcp_timeout: int = field(default_factory=lambda: _env_int("AGENTE_MCP_TIMEOUT", 60))

    # --- Busqueda web (tool web_buscar, AGENTE-M-05) ------------------------
    # URL de SearXNG. Vacia = busqueda apagada: la tool no se ofrece.
    web_url: str = field(default_factory=lambda: _env("AGENTE_WEB_URL", ""))
    web_resultados: int = field(default_factory=lambda: _env_int("AGENTE_WEB_RESULTADOS", 5))
    web_timeout: int = field(default_factory=lambda: _env_int("AGENTE_WEB_TIMEOUT", 20))

    # --- Avisos (ADR-015) ----------------------------------------------------
    # POST /avisos de toolsNTFAPI en el gateway. Vacia = los avisos no se
    # publican (el monitoreo los deja en la corrida).
    avisos_url: str = field(default_factory=lambda: _env("AGENTE_AVISOS_URL", ""))

    # --- Token de maquina (ADR-A10, AGENTE-AS-03) ----------------------------
    # Endpoint de token de Dnato (client_credentials). Vacio = los jobs no
    # pueden pedir tokens y no corren.
    dnato_token_url: str = field(default_factory=lambda: _env("AGENTE_DNATO_TOKEN_URL", ""))
    # Clave con la que se cifran los secretos de agente.credencial_empresa. NO
    # va en la base: sin ella, lo que hay en la tabla no sirve.
    clave_credenciales: str = field(default_factory=lambda: _env("AGENTE_CLAVE_CREDENCIALES", ""))

    # --- Siguiente paso (AGENTE-AS-02) ---------------------------------------
    # Valores por defecto configurables: el PM no los definio.
    sugerencias_max: int = field(default_factory=lambda: _env_int("AGENTE_SUGERENCIAS_MAX", 3))
    # Una propuesta descartada no se repite por estos dias.
    sugerencia_silencio_dias: int = field(
        default_factory=lambda: _env_int("AGENTE_SUGERENCIA_SILENCIO_DIAS", 7))
    # --- Funciones sin usar (AGENTE-CO-08) -----------------------------------
    # Cuantas recomienda Kuntur a la vez, y por cuantos dias no insiste con una
    # que la empresa marco "no me interesa". Valores por defecto del pedido.
    funciones_max: int = field(default_factory=lambda: _env_int("AGENTE_FUNCIONES_MAX", 3))
    funciones_silencio_dias: int = field(
        default_factory=lambda: _env_int("AGENTE_FUNCIONES_SILENCIO_DIAS", 30))
    # Avisar certificaciones de herramientas que vencen en estos dias o menos.
    sugerencia_dias_certificacion: int = field(
        default_factory=lambda: _env_int("AGENTE_SUGERENCIA_DIAS_CERTIFICACION", 30))
    # Cada consulta de datos de las sugerencias tiene este tope (segundos). Corren
    # a la vez: la que no llega a tiempo se saltea y las demás se muestran igual
    # (H-77). Tiene que quedar debajo de la espera del panel (30 s).
    sugerencia_timeout: int = field(
        default_factory=lambda: _env_int("AGENTE_SUGERENCIA_TIMEOUT", 12))

    # --- RAG ----------------------------------------------------------------
    rag_top_k: int = field(default_factory=lambda: _env_int("AGENTE_RAG_TOP_K", 6))
    rag_top_k_memoria: int = field(default_factory=lambda: _env_int("AGENTE_RAG_TOP_K_MEMORIA", 4))
    # Distancia coseno maxima para considerar util un fragmento. 0 = identico,
    # 1 = ortogonal. Por encima de esto, el fragmento se descarta: es preferible
    # responder "no lo tengo" a traer algo que no viene al caso.
    rag_distancia_max: float = field(
        default_factory=lambda: _env_float("AGENTE_RAG_DISTANCIA_MAX", 0.55)
    )

    # --- Loop del agente ----------------------------------------------------
    max_iteraciones: int = field(default_factory=lambda: _env_int("AGENTE_MAX_ITERACIONES", 8))

    # --- Prompts ------------------------------------------------------------
    # Carpeta con un archivo por agente (quirqui.md, kuntur.md, faustino.md).
    # Que archivo usa cada uno lo dice su configuracion en agente.agente.
    # --- Casos de uso y ayudas (H-89) ---------------------------------------
    # La raíz del repo: ahí están doctest/catalogo/ y ayuda/. El motor compara esos
    # archivos con el conocimiento al arrancar y cada tantos minutos. 0 = apagado.
    fuentes_dir: Path = field(default_factory=lambda: Path(_env("AGENTE_FUENTES_DIR", str(RAIZ))))
    sincronizar_minutos: int = field(default_factory=lambda: _env_int("AGENTE_SINCRONIZAR_MINUTOS", 10))

    prompts_dir: Path = field(
        default_factory=lambda: Path(_env("AGENTE_PROMPTS_DIR", str(RAIZ / "prompts")))
    )

    @property
    def dsn(self) -> str:
        return (
            f"host={self.db_host} port={self.db_port} dbname={self.db_name} "
            f"user={self.db_user} password={self.db_password}"
        )

    @property
    def dsn_curador(self) -> str | None:
        """La misma base con el usuario curador, o None si no esta configurado."""
        if not (self.db_curador_user and self.db_curador_password):
            return None
        return (
            f"host={self.db_host} port={self.db_port} dbname={self.db_name} "
            f"user={self.db_curador_user} password={self.db_curador_password}"
        )

    def validar(self) -> list[str]:
        """Devuelve la lista de problemas de configuracion. Vacia = todo bien."""
        problemas = []
        if not self.db_password:
            problemas.append("AGENTE_DB_PASSWORD no esta seteada")
        if not self.openrouter_api_key:
            problemas.append("OPENROUTER_API_KEY no esta seteada")
        if self.mcp_modo not in ("apim", "mi"):
            problemas.append(f"AGENTE_MCP_MODO invalido: {self.mcp_modo} (apim | mi)")
        if not self.prompts_dir.is_dir():
            problemas.append(f"No existe la carpeta de prompts {self.prompts_dir}")
        if not self.modelo:
            from . import modelos
            try:
                modelos.leer(self.modelos_ia)
            except (OSError, modelos.ListaInvalida) as e:
                problemas.append(f"Lista de modelos de IA: {e}")
        return problemas


def cargar() -> Config:
    return Config()
