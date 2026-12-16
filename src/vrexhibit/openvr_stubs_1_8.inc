// Made by tools/vrexhibit/make_stubs.py from third_party/openvr/1.8.19/openvr.h - not edited by hand.
class IVRSystemStubs : public vr::IVRSystem {
 public:
  void GetRecommendedRenderTargetSize(uint32_t *pnWidth, uint32_t *pnHeight)  override { Stub(0, "IVRSystem::GetRecommendedRenderTargetSize"); }
  HmdMatrix44_t GetProjectionMatrix(EVREye eEye, float fNearZ, float fFarZ)  override { Stub(1, "IVRSystem::GetProjectionMatrix"); return {}; }
  void GetProjectionRaw(EVREye eEye, float *pfLeft, float *pfRight, float *pfTop, float *pfBottom)  override { Stub(2, "IVRSystem::GetProjectionRaw"); }
  bool ComputeDistortion(EVREye eEye, float fU, float fV, DistortionCoordinates_t *pDistortionCoordinates)  override { Stub(3, "IVRSystem::ComputeDistortion"); return {}; }
  HmdMatrix34_t GetEyeToHeadTransform(EVREye eEye)  override { Stub(4, "IVRSystem::GetEyeToHeadTransform"); return {}; }
  bool GetTimeSinceLastVsync(float *pfSecondsSinceLastVsync, uint64_t *pulFrameCounter)  override { Stub(5, "IVRSystem::GetTimeSinceLastVsync"); return {}; }
  int32_t GetD3D9AdapterIndex()  override { Stub(6, "IVRSystem::GetD3D9AdapterIndex"); return {}; }
  void GetDXGIOutputInfo(int32_t *pnAdapterIndex)  override { Stub(7, "IVRSystem::GetDXGIOutputInfo"); }
  void GetOutputDevice(uint64_t *pnDevice, ETextureType textureType, VkInstance_T *pInstance = nullptr)  override { Stub(8, "IVRSystem::GetOutputDevice"); }
  bool IsDisplayOnDesktop()  override { Stub(9, "IVRSystem::IsDisplayOnDesktop"); return {}; }
  bool SetDisplayVisibility(bool bIsVisibleOnDesktop)  override { Stub(10, "IVRSystem::SetDisplayVisibility"); return {}; }
  void GetDeviceToAbsoluteTrackingPose(ETrackingUniverseOrigin eOrigin, float fPredictedSecondsToPhotonsFromNow, VR_ARRAY_COUNT(unTrackedDevicePoseArrayCount) TrackedDevicePose_t *pTrackedDevicePoseArray, uint32_t unTrackedDevicePoseArrayCount)  override { Stub(11, "IVRSystem::GetDeviceToAbsoluteTrackingPose"); }
  void ResetSeatedZeroPose()  override { Stub(12, "IVRSystem::ResetSeatedZeroPose"); }
  HmdMatrix34_t GetSeatedZeroPoseToStandingAbsoluteTrackingPose()  override { Stub(13, "IVRSystem::GetSeatedZeroPoseToStandingAbsoluteTrackingPose"); return {}; }
  HmdMatrix34_t GetRawZeroPoseToStandingAbsoluteTrackingPose()  override { Stub(14, "IVRSystem::GetRawZeroPoseToStandingAbsoluteTrackingPose"); return {}; }
  uint32_t GetSortedTrackedDeviceIndicesOfClass(ETrackedDeviceClass eTrackedDeviceClass, VR_ARRAY_COUNT(unTrackedDeviceIndexArrayCount) vr::TrackedDeviceIndex_t *punTrackedDeviceIndexArray, uint32_t unTrackedDeviceIndexArrayCount, vr::TrackedDeviceIndex_t unRelativeToTrackedDeviceIndex = k_unTrackedDeviceIndex_Hmd)  override { Stub(15, "IVRSystem::GetSortedTrackedDeviceIndicesOfClass"); return {}; }
  EDeviceActivityLevel GetTrackedDeviceActivityLevel(vr::TrackedDeviceIndex_t unDeviceId)  override { Stub(16, "IVRSystem::GetTrackedDeviceActivityLevel"); return {}; }
  void ApplyTransform(TrackedDevicePose_t *pOutputPose, const TrackedDevicePose_t *pTrackedDevicePose, const HmdMatrix34_t *pTransform)  override { Stub(17, "IVRSystem::ApplyTransform"); }
  vr::TrackedDeviceIndex_t GetTrackedDeviceIndexForControllerRole(vr::ETrackedControllerRole unDeviceType)  override { Stub(18, "IVRSystem::GetTrackedDeviceIndexForControllerRole"); return {}; }
  vr::ETrackedControllerRole GetControllerRoleForTrackedDeviceIndex(vr::TrackedDeviceIndex_t unDeviceIndex)  override { Stub(19, "IVRSystem::GetControllerRoleForTrackedDeviceIndex"); return {}; }
  ETrackedDeviceClass GetTrackedDeviceClass(vr::TrackedDeviceIndex_t unDeviceIndex)  override { Stub(20, "IVRSystem::GetTrackedDeviceClass"); return {}; }
  bool IsTrackedDeviceConnected(vr::TrackedDeviceIndex_t unDeviceIndex)  override { Stub(21, "IVRSystem::IsTrackedDeviceConnected"); return {}; }
  bool GetBoolTrackedDeviceProperty(vr::TrackedDeviceIndex_t unDeviceIndex, ETrackedDeviceProperty prop, ETrackedPropertyError *pError = 0L)  override { Stub(22, "IVRSystem::GetBoolTrackedDeviceProperty"); return {}; }
  float GetFloatTrackedDeviceProperty(vr::TrackedDeviceIndex_t unDeviceIndex, ETrackedDeviceProperty prop, ETrackedPropertyError *pError = 0L)  override { Stub(23, "IVRSystem::GetFloatTrackedDeviceProperty"); return {}; }
  int32_t GetInt32TrackedDeviceProperty(vr::TrackedDeviceIndex_t unDeviceIndex, ETrackedDeviceProperty prop, ETrackedPropertyError *pError = 0L)  override { Stub(24, "IVRSystem::GetInt32TrackedDeviceProperty"); return {}; }
  uint64_t GetUint64TrackedDeviceProperty(vr::TrackedDeviceIndex_t unDeviceIndex, ETrackedDeviceProperty prop, ETrackedPropertyError *pError = 0L)  override { Stub(25, "IVRSystem::GetUint64TrackedDeviceProperty"); return {}; }
  HmdMatrix34_t GetMatrix34TrackedDeviceProperty(vr::TrackedDeviceIndex_t unDeviceIndex, ETrackedDeviceProperty prop, ETrackedPropertyError *pError = 0L)  override { Stub(26, "IVRSystem::GetMatrix34TrackedDeviceProperty"); return {}; }
  uint32_t GetArrayTrackedDeviceProperty(vr::TrackedDeviceIndex_t unDeviceIndex, ETrackedDeviceProperty prop, PropertyTypeTag_t propType, void *pBuffer, uint32_t unBufferSize, ETrackedPropertyError *pError = 0L)  override { Stub(27, "IVRSystem::GetArrayTrackedDeviceProperty"); return {}; }
  uint32_t GetStringTrackedDeviceProperty(vr::TrackedDeviceIndex_t unDeviceIndex, ETrackedDeviceProperty prop, VR_OUT_STRING() char *pchValue, uint32_t unBufferSize, ETrackedPropertyError *pError = 0L)  override { Stub(28, "IVRSystem::GetStringTrackedDeviceProperty"); return {}; }
  const char * GetPropErrorNameFromEnum(ETrackedPropertyError error)  override { Stub(29, "IVRSystem::GetPropErrorNameFromEnum"); return {}; }
  bool PollNextEvent(VREvent_t *pEvent, uint32_t uncbVREvent)  override { Stub(30, "IVRSystem::PollNextEvent"); return {}; }
  bool PollNextEventWithPose(ETrackingUniverseOrigin eOrigin, VREvent_t *pEvent, uint32_t uncbVREvent, vr::TrackedDevicePose_t *pTrackedDevicePose)  override { Stub(31, "IVRSystem::PollNextEventWithPose"); return {}; }
  const char * GetEventTypeNameFromEnum(EVREventType eType)  override { Stub(32, "IVRSystem::GetEventTypeNameFromEnum"); return {}; }
  HiddenAreaMesh_t GetHiddenAreaMesh(EVREye eEye, EHiddenAreaMeshType type = k_eHiddenAreaMesh_Standard)  override { Stub(33, "IVRSystem::GetHiddenAreaMesh"); return {}; }
  bool GetControllerState(vr::TrackedDeviceIndex_t unControllerDeviceIndex, vr::VRControllerState_t *pControllerState, uint32_t unControllerStateSize)  override { Stub(34, "IVRSystem::GetControllerState"); return {}; }
  bool GetControllerStateWithPose(ETrackingUniverseOrigin eOrigin, vr::TrackedDeviceIndex_t unControllerDeviceIndex, vr::VRControllerState_t *pControllerState, uint32_t unControllerStateSize, TrackedDevicePose_t *pTrackedDevicePose)  override { Stub(35, "IVRSystem::GetControllerStateWithPose"); return {}; }
  void TriggerHapticPulse(vr::TrackedDeviceIndex_t unControllerDeviceIndex, uint32_t unAxisId, unsigned short usDurationMicroSec)  override { Stub(36, "IVRSystem::TriggerHapticPulse"); }
  const char * GetButtonIdNameFromEnum(EVRButtonId eButtonId)  override { Stub(37, "IVRSystem::GetButtonIdNameFromEnum"); return {}; }
  const char * GetControllerAxisTypeNameFromEnum(EVRControllerAxisType eAxisType)  override { Stub(38, "IVRSystem::GetControllerAxisTypeNameFromEnum"); return {}; }
  bool IsInputAvailable()  override { Stub(39, "IVRSystem::IsInputAvailable"); return {}; }
  bool IsSteamVRDrawingControllers()  override { Stub(40, "IVRSystem::IsSteamVRDrawingControllers"); return {}; }
  bool ShouldApplicationPause()  override { Stub(41, "IVRSystem::ShouldApplicationPause"); return {}; }
  bool ShouldApplicationReduceRenderingWork()  override { Stub(42, "IVRSystem::ShouldApplicationReduceRenderingWork"); return {}; }
  vr::EVRFirmwareError PerformFirmwareUpdate(vr::TrackedDeviceIndex_t unDeviceIndex)  override { Stub(43, "IVRSystem::PerformFirmwareUpdate"); return {}; }
  void AcknowledgeQuit_Exiting()  override { Stub(44, "IVRSystem::AcknowledgeQuit_Exiting"); }
  uint32_t GetAppContainerFilePaths(VR_OUT_STRING() char *pchBuffer, uint32_t unBufferSize)  override { Stub(45, "IVRSystem::GetAppContainerFilePaths"); return {}; }
  const char * GetRuntimeVersion()  override { Stub(46, "IVRSystem::GetRuntimeVersion"); return {}; }
};
class IVRCompositorStubs : public vr::IVRCompositor {
 public:
  void SetTrackingSpace(ETrackingUniverseOrigin eOrigin)  override { Stub(0, "IVRCompositor::SetTrackingSpace"); }
  ETrackingUniverseOrigin GetTrackingSpace()  override { Stub(1, "IVRCompositor::GetTrackingSpace"); return {}; }
  EVRCompositorError WaitGetPoses(VR_ARRAY_COUNT( unRenderPoseArrayCount ) TrackedDevicePose_t* pRenderPoseArray, uint32_t unRenderPoseArrayCount, VR_ARRAY_COUNT( unGamePoseArrayCount ) TrackedDevicePose_t* pGamePoseArray, uint32_t unGamePoseArrayCount)  override { Stub(2, "IVRCompositor::WaitGetPoses"); return {}; }
  EVRCompositorError GetLastPoses(VR_ARRAY_COUNT( unRenderPoseArrayCount ) TrackedDevicePose_t* pRenderPoseArray, uint32_t unRenderPoseArrayCount, VR_ARRAY_COUNT( unGamePoseArrayCount ) TrackedDevicePose_t* pGamePoseArray, uint32_t unGamePoseArrayCount)  override { Stub(3, "IVRCompositor::GetLastPoses"); return {}; }
  EVRCompositorError GetLastPoseForTrackedDeviceIndex(TrackedDeviceIndex_t unDeviceIndex, TrackedDevicePose_t *pOutputPose, TrackedDevicePose_t *pOutputGamePose)  override { Stub(4, "IVRCompositor::GetLastPoseForTrackedDeviceIndex"); return {}; }
  EVRCompositorError Submit(EVREye eEye, const Texture_t *pTexture, const VRTextureBounds_t* pBounds = 0, EVRSubmitFlags nSubmitFlags = Submit_Default)  override { Stub(5, "IVRCompositor::Submit"); return {}; }
  void ClearLastSubmittedFrame()  override { Stub(6, "IVRCompositor::ClearLastSubmittedFrame"); }
  void PostPresentHandoff()  override { Stub(7, "IVRCompositor::PostPresentHandoff"); }
  bool GetFrameTiming(Compositor_FrameTiming *pTiming, uint32_t unFramesAgo = 0)  override { Stub(8, "IVRCompositor::GetFrameTiming"); return {}; }
  uint32_t GetFrameTimings(VR_ARRAY_COUNT( nFrames ) Compositor_FrameTiming *pTiming, uint32_t nFrames)  override { Stub(9, "IVRCompositor::GetFrameTimings"); return {}; }
  float GetFrameTimeRemaining()  override { Stub(10, "IVRCompositor::GetFrameTimeRemaining"); return {}; }
  void GetCumulativeStats(Compositor_CumulativeStats *pStats, uint32_t nStatsSizeInBytes)  override { Stub(11, "IVRCompositor::GetCumulativeStats"); }
  void FadeToColor(float fSeconds, float fRed, float fGreen, float fBlue, float fAlpha, bool bBackground = false)  override { Stub(12, "IVRCompositor::FadeToColor"); }
  HmdColor_t GetCurrentFadeColor(bool bBackground = false)  override { Stub(13, "IVRCompositor::GetCurrentFadeColor"); return {}; }
  void FadeGrid(float fSeconds, bool bFadeIn)  override { Stub(14, "IVRCompositor::FadeGrid"); }
  float GetCurrentGridAlpha()  override { Stub(15, "IVRCompositor::GetCurrentGridAlpha"); return {}; }
  EVRCompositorError SetSkyboxOverride(VR_ARRAY_COUNT( unTextureCount ) const Texture_t *pTextures, uint32_t unTextureCount)  override { Stub(16, "IVRCompositor::SetSkyboxOverride"); return {}; }
  void ClearSkyboxOverride()  override { Stub(17, "IVRCompositor::ClearSkyboxOverride"); }
  void CompositorBringToFront()  override { Stub(18, "IVRCompositor::CompositorBringToFront"); }
  void CompositorGoToBack()  override { Stub(19, "IVRCompositor::CompositorGoToBack"); }
  void CompositorQuit()  override { Stub(20, "IVRCompositor::CompositorQuit"); }
  bool IsFullscreen()  override { Stub(21, "IVRCompositor::IsFullscreen"); return {}; }
  uint32_t GetCurrentSceneFocusProcess()  override { Stub(22, "IVRCompositor::GetCurrentSceneFocusProcess"); return {}; }
  uint32_t GetLastFrameRenderer()  override { Stub(23, "IVRCompositor::GetLastFrameRenderer"); return {}; }
  bool CanRenderScene()  override { Stub(24, "IVRCompositor::CanRenderScene"); return {}; }
  void ShowMirrorWindow()  override { Stub(25, "IVRCompositor::ShowMirrorWindow"); }
  void HideMirrorWindow()  override { Stub(26, "IVRCompositor::HideMirrorWindow"); }
  bool IsMirrorWindowVisible()  override { Stub(27, "IVRCompositor::IsMirrorWindowVisible"); return {}; }
  void CompositorDumpImages()  override { Stub(28, "IVRCompositor::CompositorDumpImages"); }
  bool ShouldAppRenderWithLowResources()  override { Stub(29, "IVRCompositor::ShouldAppRenderWithLowResources"); return {}; }
  void ForceInterleavedReprojectionOn(bool bOverride)  override { Stub(30, "IVRCompositor::ForceInterleavedReprojectionOn"); }
  void ForceReconnectProcess()  override { Stub(31, "IVRCompositor::ForceReconnectProcess"); }
  void SuspendRendering(bool bSuspend)  override { Stub(32, "IVRCompositor::SuspendRendering"); }
  vr::EVRCompositorError GetMirrorTextureD3D11(vr::EVREye eEye, void *pD3D11DeviceOrResource, void **ppD3D11ShaderResourceView)  override { Stub(33, "IVRCompositor::GetMirrorTextureD3D11"); return {}; }
  void ReleaseMirrorTextureD3D11(void *pD3D11ShaderResourceView)  override { Stub(34, "IVRCompositor::ReleaseMirrorTextureD3D11"); }
  vr::EVRCompositorError GetMirrorTextureGL(vr::EVREye eEye, vr::glUInt_t *pglTextureId, vr::glSharedTextureHandle_t *pglSharedTextureHandle)  override { Stub(35, "IVRCompositor::GetMirrorTextureGL"); return {}; }
  bool ReleaseSharedGLTexture(vr::glUInt_t glTextureId, vr::glSharedTextureHandle_t glSharedTextureHandle)  override { Stub(36, "IVRCompositor::ReleaseSharedGLTexture"); return {}; }
  void LockGLSharedTextureForAccess(vr::glSharedTextureHandle_t glSharedTextureHandle)  override { Stub(37, "IVRCompositor::LockGLSharedTextureForAccess"); }
  void UnlockGLSharedTextureForAccess(vr::glSharedTextureHandle_t glSharedTextureHandle)  override { Stub(38, "IVRCompositor::UnlockGLSharedTextureForAccess"); }
  uint32_t GetVulkanInstanceExtensionsRequired(VR_OUT_STRING() char *pchValue, uint32_t unBufferSize)  override { Stub(39, "IVRCompositor::GetVulkanInstanceExtensionsRequired"); return {}; }
  uint32_t GetVulkanDeviceExtensionsRequired(VkPhysicalDevice_T *pPhysicalDevice, VR_OUT_STRING() char *pchValue, uint32_t unBufferSize)  override { Stub(40, "IVRCompositor::GetVulkanDeviceExtensionsRequired"); return {}; }
  void SetExplicitTimingMode(EVRCompositorTimingMode eTimingMode)  override { Stub(41, "IVRCompositor::SetExplicitTimingMode"); }
  EVRCompositorError SubmitExplicitTimingData()  override { Stub(42, "IVRCompositor::SubmitExplicitTimingData"); return {}; }
  bool IsMotionSmoothingEnabled()  override { Stub(43, "IVRCompositor::IsMotionSmoothingEnabled"); return {}; }
  bool IsMotionSmoothingSupported()  override { Stub(44, "IVRCompositor::IsMotionSmoothingSupported"); return {}; }
  bool IsCurrentSceneFocusAppLoading()  override { Stub(45, "IVRCompositor::IsCurrentSceneFocusAppLoading"); return {}; }
};
class IVRInputStubs : public vr::IVRInput {
 public:
  EVRInputError SetActionManifestPath(const char *pchActionManifestPath)  override { Stub(0, "IVRInput::SetActionManifestPath"); return {}; }
  EVRInputError GetActionSetHandle(const char *pchActionSetName, VRActionSetHandle_t *pHandle)  override { Stub(1, "IVRInput::GetActionSetHandle"); return {}; }
  EVRInputError GetActionHandle(const char *pchActionName, VRActionHandle_t *pHandle)  override { Stub(2, "IVRInput::GetActionHandle"); return {}; }
  EVRInputError GetInputSourceHandle(const char *pchInputSourcePath, VRInputValueHandle_t *pHandle)  override { Stub(3, "IVRInput::GetInputSourceHandle"); return {}; }
  EVRInputError UpdateActionState(VR_ARRAY_COUNT( unSetCount ) VRActiveActionSet_t *pSets, uint32_t unSizeOfVRSelectedActionSet_t, uint32_t unSetCount)  override { Stub(4, "IVRInput::UpdateActionState"); return {}; }
  EVRInputError GetDigitalActionData(VRActionHandle_t action, InputDigitalActionData_t *pActionData, uint32_t unActionDataSize, VRInputValueHandle_t ulRestrictToDevice)  override { Stub(5, "IVRInput::GetDigitalActionData"); return {}; }
  EVRInputError GetAnalogActionData(VRActionHandle_t action, InputAnalogActionData_t *pActionData, uint32_t unActionDataSize, VRInputValueHandle_t ulRestrictToDevice)  override { Stub(6, "IVRInput::GetAnalogActionData"); return {}; }
  EVRInputError GetPoseActionDataRelativeToNow(VRActionHandle_t action, ETrackingUniverseOrigin eOrigin, float fPredictedSecondsFromNow, InputPoseActionData_t *pActionData, uint32_t unActionDataSize, VRInputValueHandle_t ulRestrictToDevice)  override { Stub(7, "IVRInput::GetPoseActionDataRelativeToNow"); return {}; }
  EVRInputError GetPoseActionDataForNextFrame(VRActionHandle_t action, ETrackingUniverseOrigin eOrigin, InputPoseActionData_t *pActionData, uint32_t unActionDataSize, VRInputValueHandle_t ulRestrictToDevice)  override { Stub(8, "IVRInput::GetPoseActionDataForNextFrame"); return {}; }
  EVRInputError GetSkeletalActionData(VRActionHandle_t action, InputSkeletalActionData_t *pActionData, uint32_t unActionDataSize)  override { Stub(9, "IVRInput::GetSkeletalActionData"); return {}; }
  EVRInputError GetBoneCount(VRActionHandle_t action, uint32_t* pBoneCount)  override { Stub(10, "IVRInput::GetBoneCount"); return {}; }
  EVRInputError GetBoneHierarchy(VRActionHandle_t action, VR_ARRAY_COUNT( unIndexArayCount ) BoneIndex_t* pParentIndices, uint32_t unIndexArayCount)  override { Stub(11, "IVRInput::GetBoneHierarchy"); return {}; }
  EVRInputError GetBoneName(VRActionHandle_t action, BoneIndex_t nBoneIndex, VR_OUT_STRING() char* pchBoneName, uint32_t unNameBufferSize)  override { Stub(12, "IVRInput::GetBoneName"); return {}; }
  EVRInputError GetSkeletalReferenceTransforms(VRActionHandle_t action, EVRSkeletalTransformSpace eTransformSpace, EVRSkeletalReferencePose eReferencePose, VR_ARRAY_COUNT( unTransformArrayCount ) VRBoneTransform_t *pTransformArray, uint32_t unTransformArrayCount)  override { Stub(13, "IVRInput::GetSkeletalReferenceTransforms"); return {}; }
  EVRInputError GetSkeletalTrackingLevel(VRActionHandle_t action, EVRSkeletalTrackingLevel* pSkeletalTrackingLevel)  override { Stub(14, "IVRInput::GetSkeletalTrackingLevel"); return {}; }
  EVRInputError GetSkeletalBoneData(VRActionHandle_t action, EVRSkeletalTransformSpace eTransformSpace, EVRSkeletalMotionRange eMotionRange, VR_ARRAY_COUNT( unTransformArrayCount ) VRBoneTransform_t *pTransformArray, uint32_t unTransformArrayCount)  override { Stub(15, "IVRInput::GetSkeletalBoneData"); return {}; }
  EVRInputError GetSkeletalSummaryData(VRActionHandle_t action, EVRSummaryType eSummaryType, VRSkeletalSummaryData_t * pSkeletalSummaryData)  override { Stub(16, "IVRInput::GetSkeletalSummaryData"); return {}; }
  EVRInputError GetSkeletalBoneDataCompressed(VRActionHandle_t action, EVRSkeletalMotionRange eMotionRange, VR_OUT_BUFFER_COUNT( unCompressedSize ) void *pvCompressedData, uint32_t unCompressedSize, uint32_t *punRequiredCompressedSize)  override { Stub(17, "IVRInput::GetSkeletalBoneDataCompressed"); return {}; }
  EVRInputError DecompressSkeletalBoneData(const void *pvCompressedBuffer, uint32_t unCompressedBufferSize, EVRSkeletalTransformSpace eTransformSpace, VR_ARRAY_COUNT( unTransformArrayCount ) VRBoneTransform_t *pTransformArray, uint32_t unTransformArrayCount)  override { Stub(18, "IVRInput::DecompressSkeletalBoneData"); return {}; }
  EVRInputError TriggerHapticVibrationAction(VRActionHandle_t action, float fStartSecondsFromNow, float fDurationSeconds, float fFrequency, float fAmplitude, VRInputValueHandle_t ulRestrictToDevice)  override { Stub(19, "IVRInput::TriggerHapticVibrationAction"); return {}; }
  EVRInputError GetActionOrigins(VRActionSetHandle_t actionSetHandle, VRActionHandle_t digitalActionHandle, VR_ARRAY_COUNT( originOutCount ) VRInputValueHandle_t *originsOut, uint32_t originOutCount)  override { Stub(20, "IVRInput::GetActionOrigins"); return {}; }
  EVRInputError GetOriginLocalizedName(VRInputValueHandle_t origin, VR_OUT_STRING() char *pchNameArray, uint32_t unNameArraySize, int32_t unStringSectionsToInclude)  override { Stub(21, "IVRInput::GetOriginLocalizedName"); return {}; }
  EVRInputError GetOriginTrackedDeviceInfo(VRInputValueHandle_t origin, InputOriginInfo_t *pOriginInfo, uint32_t unOriginInfoSize)  override { Stub(22, "IVRInput::GetOriginTrackedDeviceInfo"); return {}; }
  EVRInputError GetActionBindingInfo(VRActionHandle_t action, InputBindingInfo_t *pOriginInfo, uint32_t unBindingInfoSize, uint32_t unBindingInfoCount, uint32_t *punReturnedBindingInfoCount)  override { Stub(23, "IVRInput::GetActionBindingInfo"); return {}; }
  EVRInputError ShowActionOrigins(VRActionSetHandle_t actionSetHandle, VRActionHandle_t ulActionHandle)  override { Stub(24, "IVRInput::ShowActionOrigins"); return {}; }
  EVRInputError ShowBindingsForActionSet(VR_ARRAY_COUNT( unSetCount ) VRActiveActionSet_t *pSets, uint32_t unSizeOfVRSelectedActionSet_t, uint32_t unSetCount, VRInputValueHandle_t originToHighlight)  override { Stub(25, "IVRInput::ShowBindingsForActionSet"); return {}; }
  bool IsUsingLegacyInput()  override { Stub(26, "IVRInput::IsUsingLegacyInput"); return {}; }
  EVRInputError OpenBindingUI(const char* pchAppKey, VRActionSetHandle_t ulActionSetHandle, VRInputValueHandle_t ulDeviceHandle, bool bShowOnDesktop)  override { Stub(27, "IVRInput::OpenBindingUI"); return {}; }
};
