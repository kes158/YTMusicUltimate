# 프리미엄 로고

프리미엄 옵션 → 백그라운드 재생 아래의 **프리미엄 로고로 변경**을 켜고 앱을 다시 시작합니다. 기본값은 꺼짐이며 YTMusicUltimate 전체 활성화 설정을 따릅니다.

## YouTube Music 9.47.2 IPA에서 확인한 내용

- `YTMResources +ytmLogoNavigationBarImageName`은 `ytm-logo-white-ringo2` 또는 `ytm-logo-white-ringo3`을 선택합니다.
- `YTMResources +ytmLogoNavigationBarImage`가 해당 이름으로 이미지를 로드합니다.
- `+ytmLogoNavigationBarImageSizeWithHeight:maxWidth:`는 위 이미지 getter의 반환 이미지 크기로 내비게이션 로고 크기를 계산합니다. 따라서 이미지 getter를 교체하면 기존 크기 계산도 프리미엄 이미지 비율을 사용합니다.
- `Innertube_Resources.bundle/Assets.car`에 `youtube_premium_logo`, `youtube_premium_logo_white`, `youtube_premium_logo_cairo`, `youtube_premium_logo_dark_cairo`가 존재합니다.
- `YTUIResources +youtubePremiumLogoWithPageStyle:`는 앱의 Cairo 선택 설정과 페이지 스타일에 맞는 프리미엄 로고를 반환합니다. 기존 홈 로고는 흰색이므로 페이지 스타일 1을 사용합니다.

[YTKACE](https://github.com/itzzace/ytkace/blob/3da1f8cf061674432398f3f83334d1256db01654/Tweak/Features/Appearance/PremiumLogoHooks.mm)의 프리미엄 로고 리소스 선택 방식을 참고했습니다. YouTube Music에서는 확인된 내비게이션 이미지 getter만 교체합니다.

IPA의 리소스와 ARM64 메서드 분석으로 확인한 결과이며, iOS에서 실제 실행한 결과는 아닙니다. 기기에서는 옵션을 켜고 앱을 다시 시작한 뒤 홈 상단 로고와 비율을 확인하고, 옵션을 끄거나 전체 활성화를 끈 뒤 재시작했을 때 원래 로고로 복원되는지 확인해야 합니다.
