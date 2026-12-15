package com.idmission.newsdkflutter.flutter_plugin_identity_sdk;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertNull;

import com.idmission.sdk2.client.model.AdditionalCustomerFlagData;
import com.idmission.sdk2.client.model.DeDupDataRequiredInResponse;
import com.idmission.sdk2.client.model.DeDuplicationRequired;
import com.idmission.sdk2.client.model.DeduplicationSynchronous;
import com.idmission.sdk2.client.model.ManualReviewRequired;
import com.idmission.sdk2.client.model.SDKCustomizationOptions;

import org.junit.Test;

/** Checks that option keys reach the real SDK setters. */
public class IdmOptionsMapperTest {

    @Test
    public void noOptionsMeansNull() {
        assertNull(IdmOptionsMapper.buildFlags(null, null));
        assertNull(IdmOptionsMapper.buildFlags(null, "{}"));
        assertNull(IdmOptionsMapper.buildCustomization(null, null));
    }

    @Test
    public void appliesRequestFlags() {
        AdditionalCustomerFlagData flags = IdmOptionsMapper.buildFlags(null,
                "{\"deDuplicationRequired\":\"Y\",\"deduplicationSynchronous\":\"Y\","
                        + "\"deDupDataRequiredInResponse\":\"N\",\"manualReviewRequired\":\"F\","
                        + "\"clientTraceId\":\"trace-1\",\"detectLabel\":\"Y\","
                        + "\"customerDataMatchConfig\":{\"nameMatch\":\"Y\",\"nameMatchThreshold\":\"70\"},"
                        + "\"agentCountry\":\"iOS only, skipped\"}");

        assertNotNull(flags);
        assertEquals(DeDuplicationRequired.Y, flags.getDeDuplicationRequired());
        assertEquals(DeduplicationSynchronous.Y, flags.getDeduplicationSynchronous());
        assertEquals(DeDupDataRequiredInResponse.N, flags.getDeDupDataRequiredInResponse());
        assertEquals(ManualReviewRequired.F, flags.getManualReviewRequired());
        assertEquals("trace-1", flags.getClientTraceId());
        assertEquals("Y", flags.getDetectLabel());
        assertEquals("Y", flags.getCustomerDataMatchConfig().getNameMatch());
        assertEquals("70", flags.getCustomerDataMatchConfig().getNameMatchThreshold());
    }

    @Test
    public void appliesNestedCustomization() {
        SDKCustomizationOptions options = IdmOptionsMapper.buildCustomization(null,
                "{\"debugMode\":true,\"defaultDocumentCamera\":\"front\","
                        + "\"selfieCaptureCustomizationOptions\":{\"enableSelfieInstructionScreen\":false,"
                        + "\"colorOptions\":{\"captureScreenBgColor\":\"#FFFFFF\"},"
                        + "\"captureOptions\":{\"eyeOpenProbability\":0.4}},"
                        + "\"idCaptureCustomizationOptions\":{\"captureOptions\":{\"focusThreshold\":0.7,\"notASetting\":1}}}");

        assertNotNull(options);
        assertEquals(true, options.isDebugMode());
        assertEquals("FRONT", options.getDefaultDocumentCamera().name());
        assertEquals(false, options.getSelfieCaptureCustomizationOptions().getEnableSelfieInstructionScreen());
        assertEquals("#FFFFFF", options.getSelfieCaptureCustomizationOptions().getColorOptions().getCaptureScreenBgColor());
        assertEquals(0.4f, options.getSelfieCaptureCustomizationOptions().getCaptureOptions().getEyeOpenProbability(), 0.0001f);
        assertEquals(0.7f, options.getIdCaptureCustomizationOptions().getCaptureOptions().getFocusThreshold(), 0.0001f);
    }

    // Every Android name that the Dart IdmCommonSettings class produces must
    // exist in the SDK; this JSON is what IdmCommonSettings.toAndroid() sends
    // with every field set.
    @Test
    public void appliesEveryCommonSetting() {
        SDKCustomizationOptions o = IdmOptionsMapper.buildCustomization(null,
                "{\"debugMode\":true,\"defaultLiveFaceCamera\":\"BACK\",\"liveFaceCameraToggle\":true,"
                        + "\"idCaptureCustomizationOptions\":{\"enableIdInstructionScreen\":true,\"enableIDCapture4K\":true,"
                        + "\"enableUploadIDData\":true,\"enableRealIDDetection\":true,"
                        + "\"captureOptions\":{\"idCapturePreviewEnabled\":true},"
                        + "\"stringOptions\":{\"idInstructionText\":\"id text\",\"idInstructionScreenButtonText\":\"id button\"},"
                        + "\"colorOptions\":{\"instructionScreenBackgroundColor\":\"#000001\",\"instructionScreenLabelTextColor\":\"#000002\","
                        + "\"instructionScreenButtonBackgroundColor\":\"#000003\",\"instructionScreenButtonTextColor\":\"#000004\","
                        + "\"captureScreenBgColor\":\"#000005\"}},"
                        + "\"selfieCaptureCustomizationOptions\":{\"enableSelfieInstructionScreen\":true,"
                        + "\"captureOptions\":{\"selfieCapturePreviewEnabled\":true,\"capture4K\":true,\"uploadFaceData\":true},"
                        + "\"stringOptions\":{\"selfieInstructionText\":\"selfie text\",\"selfieInstructionScreenButtonText\":\"selfie button\"},"
                        + "\"colorOptions\":{\"instructionScreenBackgroundColor\":\"#000011\",\"instructionScreenLabelTextColor\":\"#000012\","
                        + "\"instructionScreenButtonBackgroundColor\":\"#000013\",\"instructionScreenButtonTextColor\":\"#000014\","
                        + "\"captureScreenBgColor\":\"#000015\"}}}");

        assertNotNull(o);
        assertEquals(true, o.isDebugMode());
        assertEquals("BACK", o.getDefaultLiveFaceCamera().name());
        assertEquals(true, o.getLiveFaceCameraToggle());

        com.idmission.sdk2.client.model.IDCaptureCustomizationOptions id = o.getIdCaptureCustomizationOptions();
        assertEquals(true, id.getEnableIdInstructionScreen());
        assertEquals(true, id.getEnableIDCapture4K());
        assertEquals(true, id.getEnableUploadIDData());
        assertEquals(true, id.getEnableRealIDDetection());
        assertEquals(true, id.getCaptureOptions().isIDCapturePreviewEnabled());
        assertEquals("id text", id.getStringOptions().getIdInstructionText());
        assertEquals("id button", id.getStringOptions().getIdInstructionScreenButtonText());
        assertEquals("#000001", id.getColorOptions().getInstructionScreenBackgroundColor());
        assertEquals("#000002", id.getColorOptions().getInstructionScreenLabelTextColor());
        assertEquals("#000003", id.getColorOptions().getInstructionScreenButtonBackgroundColor());
        assertEquals("#000004", id.getColorOptions().getInstructionScreenButtonTextColor());
        assertEquals("#000005", id.getColorOptions().getCaptureScreenBgColor());

        com.idmission.sdk2.client.model.SelfieCaptureCustomizationOptions selfie = o.getSelfieCaptureCustomizationOptions();
        assertEquals(true, selfie.getEnableSelfieInstructionScreen());
        assertEquals(true, selfie.getCaptureOptions().isSelfieCapturePreviewEnabled());
        assertEquals(true, selfie.getCaptureOptions().getCapture4K());
        assertEquals(true, selfie.getCaptureOptions().getUploadFaceData());
        assertEquals("selfie text", selfie.getStringOptions().getSelfieInstructionText());
        assertEquals("selfie button", selfie.getStringOptions().getSelfieInstructionScreenButtonText());
        assertEquals("#000011", selfie.getColorOptions().getInstructionScreenBackgroundColor());
        assertEquals("#000012", selfie.getColorOptions().getInstructionScreenLabelTextColor());
        assertEquals("#000013", selfie.getColorOptions().getInstructionScreenButtonBackgroundColor());
        assertEquals("#000014", selfie.getColorOptions().getInstructionScreenButtonTextColor());
        assertEquals("#000015", selfie.getColorOptions().getCaptureScreenBgColor());
    }

    // The all-settings test relies on unknown names being reported.
    @Test
    public void reportsUnknownSettings() {
        IdmOptionsMapper.problems.clear();
        IdmOptionsMapper.buildCustomization(null,
                "{\"selfieCaptureCustomizationOptions\":{\"colorOptions\":{\"notARealColor\":\"#FFFFFF\"}}}");
        assertEquals(1, IdmOptionsMapper.problems.size());
        assertEquals("unknown sdkCustomization.selfieCaptureCustomizationOptions.colorOptions.notARealColor",
                IdmOptionsMapper.problems.get(0));
    }
}
