# 서비스 센터 — 실시간 무료 TV

한국 공중파·종편·뉴스·바둑·교양·홈쇼핑 실시간 방송을 한곳에서 편안하게 볼 수 있는 웹앱 및 안드로이드 앱 프로젝트입니다.

## 주요 파일 구조
- `index.html`, `manifest.json`, `icon.svg`: 웹앱 본체 (단독 실행 가능)
- `web/`: GitHub Pages / Netlify 등 웹 호스팅 배포용 폴더
- `serve-lan.ps1`: 같은 와이파이 내 다른 기기 접속용 로컬 서버
- `android-app/`: 안드로이드 WebView 앱 소스 및 `build-apk.ps1` 빌드 스크립트
- `dist/service-center-v1.0.apk`: 안드로이드 설치용 APK

## 다른 PC에서 이어서 작업하기
```bash
git clone <저장소-URL>
cd service-center
```
`web/` 폴더는 `main` 브랜치에 push하면 GitHub Pages로 자동 배포됩니다.
