$(warning "Your build will be signed using AfterLifeOS Keys")

PRODUCT_DEFAULT_DEV_CERTIFICATE := vendor/afterlife-priv/keys/releasekey

PRODUCT_CERTIFICATE_OVERRIDES := \
    AdServicesApk:releasekey \
    FederatedCompute:releasekey \
    HalfSheetUX:releasekey \
    HealthConnectBackupRestore:releasekey \
    HealthConnectController:releasekey \
    OsuLogin:releasekey \
    SafetyCenterResources:releasekey \
    ServiceConnectivityResources:releasekey \
    ServiceUwbResources:releasekey \
    ServiceWifiResources:releasekey \
    WifiDialog:releasekey
