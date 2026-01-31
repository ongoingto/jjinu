# LEET Core Server Schemas

All responses are JSON only (no extra text).

## POST /sessions
**Request**
```json
{
  "sessions": [
    {
      "startedAt": "2024-07-01T12:34:56Z",
      "durationSeconds": 1500,
      "success": true,
      "mission": {
        "title": "언어이해 구조 스케치 1지문",
        "isCore": true,
        "timeLimitMinutes": 25
      },
      "preCheck": {
        "condition": "중",
        "distractor": "없음",
        "goalOneLine": "주제/대립축 1줄 요약"
      },
      "reflection": {
        "struggle": "조건누락",
        "cause": "표지어미탐지",
        "note": "근거 확인이 부족했다"
      }
    }
  ]
}
```

**Response**
```json
{ "status": "ok" }
```

## GET /profile
**Response**
```json
{
  "days": 14,
  "totalSeconds": 10800,
  "successRate": 0.72,
  "topStruggle": [
    { "tag": "조건누락", "count": 4 },
    { "tag": "시간부족", "count": 2 }
  ],
  "topCause": [
    { "tag": "표지어미탐지", "count": 3 }
  ]
}
```

## GET /briefing
**Response**
```json
{
  "brief": "오늘은 핵심 미션을 먼저 끝내고 옵션을 추가하세요.",
  "dont": "정답 근거를 확인하지 않은 채 넘어가지 마세요.",
  "ifCollapse": "실수가 누적되면 시간 배분 리허설로 전환하세요."
}
```

## POST /coach
**Request**
```json
{
  "input": {
    "missionTitle": "언어이해 구조 스케치 1지문",
    "durationSeconds": 1500,
    "success": true,
    "struggleTag": "조건누락",
    "causeTag": "표지어미탐지",
    "note": "근거를 놓쳤다",
    "struggleFrequency": { "조건누락": 3 },
    "causeFrequency": { "표지어미탐지": 2 }
  }
}
```

**Response**
```json
{
  "nextAction": "조건누락 패턴을 끊기 위해 첫 문장에 근거 줄을 표시하세요.",
  "avoidAction": "표지어미탐지 상황에서는 답을 섣불리 확정하지 마세요.",
  "microDrill": {
    "title": "근거 줄 고정 5분 드릴",
    "minutes": 5,
    "steps": [
      "문항 2개를 선택해 근거 줄을 표시한다.",
      "근거 없는 선택지는 즉시 제외한다.",
      "정답 근거를 한 문장으로 요약한다."
    ]
  }
}
```
