from __future__ import annotations

import json
import os
import sqlite3
from datetime import date, datetime, timedelta
from typing import List, Optional

from fastapi import FastAPI, Header, HTTPException
from pydantic import BaseModel, Field

DB_PATH = os.getenv("LEETCORE_DB", "leetcore.db")


def get_db() -> sqlite3.Connection:
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def init_db() -> None:
    with get_db() as conn:
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS sessions (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                user_id TEXT NOT NULL,
                started_at TEXT NOT NULL,
                duration_seconds INTEGER NOT NULL,
                success INTEGER NOT NULL,
                mission_title TEXT NOT NULL,
                mission_is_core INTEGER NOT NULL,
                mission_time_limit INTEGER NOT NULL,
                precheck_condition TEXT NOT NULL,
                precheck_distractor TEXT NOT NULL,
                precheck_goal TEXT NOT NULL,
                reflection_struggle TEXT NOT NULL,
                reflection_cause TEXT NOT NULL,
                reflection_note TEXT NOT NULL
            )
            """
        )
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS profile_summaries (
                user_id TEXT PRIMARY KEY,
                generated_at TEXT NOT NULL,
                days INTEGER NOT NULL,
                total_seconds INTEGER NOT NULL,
                success_rate REAL NOT NULL,
                top_struggle TEXT NOT NULL,
                top_cause TEXT NOT NULL
            )
            """
        )
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS daily_briefings (
                user_id TEXT NOT NULL,
                briefing_date TEXT NOT NULL,
                brief TEXT NOT NULL,
                dont TEXT NOT NULL,
                if_collapse TEXT NOT NULL,
                PRIMARY KEY (user_id, briefing_date)
            )
            """
        )


class MissionDTO(BaseModel):
    title: str
    isCore: bool
    timeLimitMinutes: int


class PreCheckDTO(BaseModel):
    condition: str
    distractor: str
    goalOneLine: str


class ReflectionDTO(BaseModel):
    struggle: str
    cause: str
    note: str


class SessionDTO(BaseModel):
    startedAt: datetime
    durationSeconds: int
    success: bool
    mission: MissionDTO
    preCheck: PreCheckDTO
    reflection: ReflectionDTO


class SessionUploadRequest(BaseModel):
    sessions: List[SessionDTO]


class TagCount(BaseModel):
    tag: str
    count: int


class ProfileSummary(BaseModel):
    days: int
    totalSeconds: int
    successRate: float
    topStruggle: List[TagCount]
    topCause: List[TagCount]


class DailyBriefing(BaseModel):
    brief: str
    dont: str
    ifCollapse: str


class MicroDrill(BaseModel):
    title: str
    minutes: int = Field(5, ge=1, le=30)
    steps: List[str]


class ReflectionCoachResponse(BaseModel):
    nextAction: str
    avoidAction: str
    microDrill: MicroDrill


class ReflectionCoachInput(BaseModel):
    missionTitle: str
    durationSeconds: int
    success: bool
    struggleTag: str
    causeTag: str
    note: str
    struggleFrequency: dict[str, int]
    causeFrequency: dict[str, int]


class ReflectionCoachRequest(BaseModel):
    input: ReflectionCoachInput


app = FastAPI(title="LEET Core AI Coach")


@app.on_event("startup")
def startup() -> None:
    init_db()


def require_user_id(user_id: Optional[str]) -> str:
    if not user_id:
        raise HTTPException(status_code=400, detail="X-User-ID header required")
    return user_id


def compute_profile_summary(user_id: str, days: int = 14) -> ProfileSummary:
    from_date = datetime.utcnow() - timedelta(days=days)
    with get_db() as conn:
        rows = conn.execute(
            """
            SELECT duration_seconds, success, reflection_struggle, reflection_cause
            FROM sessions
            WHERE user_id = ? AND started_at >= ?
            """,
            (user_id, from_date.isoformat()),
        ).fetchall()
    total_seconds = sum(row["duration_seconds"] for row in rows)
    success_rate = (sum(row["success"] for row in rows) / len(rows)) if rows else 0.0
    struggle_counts: dict[str, int] = {}
    cause_counts: dict[str, int] = {}
    for row in rows:
        struggle_counts[row["reflection_struggle"]] = struggle_counts.get(row["reflection_struggle"], 0) + 1
        cause_counts[row["reflection_cause"]] = cause_counts.get(row["reflection_cause"], 0) + 1
    top_struggle = [
        TagCount(tag=tag, count=count)
        for tag, count in sorted(struggle_counts.items(), key=lambda kv: kv[1], reverse=True)[:5]
    ]
    top_cause = [
        TagCount(tag=tag, count=count)
        for tag, count in sorted(cause_counts.items(), key=lambda kv: kv[1], reverse=True)[:5]
    ]
    summary = ProfileSummary(
        days=days,
        totalSeconds=total_seconds,
        successRate=round(success_rate, 3),
        topStruggle=top_struggle,
        topCause=top_cause,
    )
    with get_db() as conn:
        conn.execute(
            """
            INSERT INTO profile_summaries (user_id, generated_at, days, total_seconds, success_rate, top_struggle, top_cause)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(user_id) DO UPDATE SET
                generated_at = excluded.generated_at,
                days = excluded.days,
                total_seconds = excluded.total_seconds,
                success_rate = excluded.success_rate,
                top_struggle = excluded.top_struggle,
                top_cause = excluded.top_cause
            """,
            (
                user_id,
                datetime.utcnow().isoformat(),
                summary.days,
                summary.totalSeconds,
                summary.successRate,
                json.dumps([item.dict() for item in summary.topStruggle], ensure_ascii=False),
                json.dumps([item.dict() for item in summary.topCause], ensure_ascii=False),
            ),
        )
    return summary


def generate_briefing(summary: ProfileSummary) -> DailyBriefing:
    if summary.successRate < 0.5:
        brief = "오늘은 분량을 줄이고 성공 기준을 단순화하세요."
        dont = "무리하게 어려운 지문을 붙잡지 마세요."
        if_collapse = "집중이 흐트러지면 10분 휴식 후 최소 미션으로 전환하세요."
    else:
        brief = "오늘은 핵심 미션을 먼저 끝내고 옵션을 추가하세요."
        dont = "정답 근거를 확인하지 않은 채 넘어가지 마세요."
        if_collapse = "실수가 누적되면 시간 배분 리허설로 전환하세요."
    return DailyBriefing(brief=brief, dont=dont, ifCollapse=if_collapse)


def generate_coach(input_data: ReflectionCoachInput) -> ReflectionCoachResponse:
    next_action = f"{input_data.struggleTag} 패턴을 끊기 위해 첫 문장에 근거 줄을 표시하세요."
    avoid_action = f"{input_data.causeTag} 상황에서는 답을 섣불리 확정하지 마세요."
    micro = MicroDrill(
        title="근거 줄 고정 5분 드릴",
        minutes=5,
        steps=[
            "문항 2개를 선택해 근거 줄을 표시한다.",
            "근거 없는 선택지는 즉시 제외한다.",
            "정답 근거를 한 문장으로 요약한다.",
        ],
    )
    return ReflectionCoachResponse(nextAction=next_action, avoidAction=avoid_action, microDrill=micro)


@app.post("/sessions")
def upload_sessions(
    payload: SessionUploadRequest,
    x_user_id: Optional[str] = Header(default=None, convert_underscores=False),
) -> dict:
    user_id = require_user_id(x_user_id)
    with get_db() as conn:
        for session in payload.sessions:
            conn.execute(
                """
                INSERT INTO sessions (
                    user_id, started_at, duration_seconds, success,
                    mission_title, mission_is_core, mission_time_limit,
                    precheck_condition, precheck_distractor, precheck_goal,
                    reflection_struggle, reflection_cause, reflection_note
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    user_id,
                    session.startedAt.isoformat(),
                    session.durationSeconds,
                    int(session.success),
                    session.mission.title,
                    int(session.mission.isCore),
                    session.mission.timeLimitMinutes,
                    session.preCheck.condition,
                    session.preCheck.distractor,
                    session.preCheck.goalOneLine,
                    session.reflection.struggle,
                    session.reflection.cause,
                    session.reflection.note,
                ),
            )
    compute_profile_summary(user_id)
    return {"status": "ok"}


@app.get("/profile", response_model=ProfileSummary)
def get_profile(
    x_user_id: Optional[str] = Header(default=None, convert_underscores=False),
) -> ProfileSummary:
    user_id = require_user_id(x_user_id)
    with get_db() as conn:
        row = conn.execute(
            "SELECT * FROM profile_summaries WHERE user_id = ?",
            (user_id,),
        ).fetchone()
    if row is None:
        return compute_profile_summary(user_id)
    return ProfileSummary(
        days=row["days"],
        totalSeconds=row["total_seconds"],
        successRate=row["success_rate"],
        topStruggle=[TagCount(**item) for item in json.loads(row["top_struggle"])],
        topCause=[TagCount(**item) for item in json.loads(row["top_cause"])],
    )


@app.get("/briefing", response_model=DailyBriefing)
def get_briefing(
    x_user_id: Optional[str] = Header(default=None, convert_underscores=False),
) -> DailyBriefing:
    user_id = require_user_id(x_user_id)
    today = date.today().isoformat()
    with get_db() as conn:
        row = conn.execute(
            "SELECT * FROM daily_briefings WHERE user_id = ? AND briefing_date = ?",
            (user_id, today),
        ).fetchone()
        if row:
            return DailyBriefing(brief=row["brief"], dont=row["dont"], ifCollapse=row["if_collapse"])
    summary = compute_profile_summary(user_id)
    briefing = generate_briefing(summary)
    with get_db() as conn:
        conn.execute(
            """
            INSERT INTO daily_briefings (user_id, briefing_date, brief, dont, if_collapse)
            VALUES (?, ?, ?, ?, ?)
            ON CONFLICT(user_id, briefing_date) DO UPDATE SET
                brief = excluded.brief,
                dont = excluded.dont,
                if_collapse = excluded.if_collapse
            """,
            (user_id, today, briefing.brief, briefing.dont, briefing.ifCollapse),
        )
    return briefing


@app.post("/coach", response_model=ReflectionCoachResponse)
def coach(
    payload: ReflectionCoachRequest,
    x_user_id: Optional[str] = Header(default=None, convert_underscores=False),
) -> ReflectionCoachResponse:
    _ = require_user_id(x_user_id)
    return generate_coach(payload.input)
