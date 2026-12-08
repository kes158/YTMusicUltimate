# 프리미엄 로고

프리미엄 옵션 → 백그라운드 재생 아래의 **프리미엄 로고 변경**을 켜고 앱을 다시 시작합니다. 설정을 바꾸면 기존 프록시 설정과 같은 재시작 안내가 표시됩니다. **나중에**는 설정을 저장한 채 안내만 닫고, **지금 앱 종료**는 저장 후 앱을 종료합니다. 기본값은 꺼짐이며 YTMusicUltimate 전체 활성화 설정을 따릅니다.

## YouTube Music 9.47.2 IPA에서 확인한 내용

- `YTMResources +ytmLogoNavigationBarImageName`은 `ytm-logo-white-ringo2` 또는 `ytm-logo-white-ringo3`을 선택합니다.
- `YTMResources +ytmLogoNavigationBarImage`가 해당 이름으로 이미지를 로드합니다.
- `+ytmLogoNavigationBarImageSizeWithHeight:maxWidth:`는 위 이미지 getter의 반환 이미지 크기로 내비게이션 로고 크기를 계산합니다. 따라서 이미지 getter를 교체하면 기존 크기 계산도 프리미엄 이미지 비율을 사용합니다.
- `Innertube_Resources.bundle/Assets.car`에 `youtube_premium_logo`, `youtube_premium_logo_white`, `youtube_premium_logo_cairo`, `youtube_premium_logo_dark_cairo`가 존재합니다.
- `YTUIResources +youtubePremiumLogoWithPageStyle:`는 앱의 Cairo 선택 설정과 페이지 스타일에 맞는 프리미엄 로고를 반환합니다. 기존 홈 로고는 흰색이므로 페이지 스타일 1을 사용합니다. 이 이미지는 일반 YouTube 아이콘도 포함하므로 전체 이미지를 그대로 사용하지 않습니다. 투명한 열을 기준으로 원래 Music 로고의 첫 아이콘과 프리미엄 로고의 글자 부분을 분리해 합칩니다. Music 아이콘의 모양과 높이를 유지하고 텍스트만 Premium으로 바꿉니다. Premium 글자의 투명 여백은 제외하고, 실제 글자 영역을 원래 Music 글자와 같은 높이·세로 위치·아이콘 간격에 맞춥니다. 글자가 더 길어진 만큼 가로 폭만 늘립니다. 원본 이미지가 달라지면 합성 캐시를 갱신합니다.

[YTKACE](https://github.com/itzzace/ytkace/blob/3da1f8cf061674432398f3f83334d1256db01654/Tweak/Features/Appearance/PremiumLogoHooks.mm)의 프리미엄 로고 리소스 선택 방식을 참고했습니다. YouTube Music에서는 확인된 내비게이션 이미지 getter만 교체합니다.

IPA의 리소스와 ARM64 메서드 분석으로 확인한 결과이며, iOS에서 실제 실행한 결과는 아닙니다. 기기에서는 옵션을 켜고 앱을 다시 시작한 뒤 홈 상단 로고와 비율을 확인하고, 옵션을 끄거나 전체 활성화를 끈 뒤 재시작했을 때 원래 로고로 복원되는지 확인해야 합니다.
