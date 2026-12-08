/*
 * AGS-W09 power HAL
 *
 * 官方 vendor 的 power.qcom.so 不识别 CM 的 profile 扩展
 * （POWER_FEATURE_SUPPORTED_PROFILES），导致 CMParts 的
 * "Battery saver and performance" 没有设备性能档位。本 HAL 作为一层
 * shim：向 framework 报告 3 档 profile（省电/均衡/性能），并在
 * POWER_HINT_SET_PROFILE 时切换 CPU governor/最高频率；其余 hint 与
 * feature 转发给官方 power.qcom.so，保留 QCOM 的交互/boost 行为。
 *
 * 由 PowerManagerService JNI 优先加载（/system/lib{,64}/power.agsw09.so；
 * 7.1 classloader-namespace 不允许 dlopen /system/lib64/hw 下的库）。
 */

#define LOG_TAG "power_agsw09"

#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

#include <hardware/hardware.h>
#include <hardware/power.h>

#include <cutils/log.h>

#define CPU_COUNT 4
#define CPUFREQ_GOVERNOR "/sys/devices/system/cpu/cpu%d/cpufreq/scaling_governor"
#define CPUFREQ_MAX_FREQ "/sys/devices/system/cpu/cpu%d/cpufreq/scaling_max_freq"

/* 本机 4×A53 1.4016GHz；最高档 1401000kHz，省电档限制到最低档 960MHz */
#define FREQ_MAX_KHZ 1401000
#define FREQ_POWERSAVE_KHZ 960000

/* 官方 QCOM power HAL（power.qcom.so），用于转发非 profile 调用 */
static struct power_module *vendor_module;

static int write_sysfs(const char *path, const char *value)
{
    int fd = open(path, O_WRONLY | O_CLOEXEC);
    if (fd < 0) {
        return -errno;
    }
    int len = (int)strlen(value);
    int rc = (int)write(fd, value, len);
    int saved_errno = errno;
    close(fd);
    return (rc == len) ? 0 : -saved_errno;
}

static void apply_profile(int profile)
{
    const char *governor;
    int max_freq;

    switch (profile) {
    case 0: /* PROFILE_POWER_SAVE */
        governor = "interactive";
        max_freq = FREQ_POWERSAVE_KHZ;
        break;
    case 2: /* PROFILE_HIGH_PERFORMANCE */
        governor = "performance";
        max_freq = FREQ_MAX_KHZ;
        break;
    case 1: /* PROFILE_BALANCED */
    default:
        governor = "interactive";
        max_freq = FREQ_MAX_KHZ;
        break;
    }

    char path[128];
    char val[32];
    for (int i = 0; i < CPU_COUNT; i++) {
        snprintf(path, sizeof(path), CPUFREQ_MAX_FREQ, i);
        snprintf(val, sizeof(val), "%d", max_freq);
        if (write_sysfs(path, val) != 0) {
            ALOGE("failed to write %s=%s: %s", path, val, strerror(errno));
        }
        snprintf(path, sizeof(path), CPUFREQ_GOVERNOR, i);
        if (write_sysfs(path, governor) != 0) {
            ALOGE("failed to write %s=%s: %s", path, governor, strerror(errno));
        }
    }
    ALOGI("profile=%d governor=%s max_freq=%dkHz", profile, governor, max_freq);
}

static int vendor_has_feature_api(void)
{
    return vendor_module != NULL &&
           vendor_module->common.module_api_version >= POWER_MODULE_API_VERSION_0_3;
}

static void agsw09_init(struct power_module *module)
{
    /* 加载官方 power HAL（libhardware 按 power.qcom.so 变体选择） */
    int rc = hw_get_module(POWER_HARDWARE_MODULE_ID,
            (const struct hw_module_t **)&vendor_module);
    if (rc == 0 && vendor_module != NULL) {
        ALOGI("loaded vendor power HAL (api 0x%x)",
                vendor_module->common.module_api_version);
        if (vendor_module->init) {
            vendor_module->init(vendor_module);
        }
    } else {
        ALOGW("vendor power HAL not available (%s)", strerror(-rc));
        vendor_module = NULL;
    }

    /* 系统启动早期先应用均衡档，framework 就绪后会按用户设置重发 */
    apply_profile(1);
}

static void agsw09_setInteractive(struct power_module *module, int on)
{
    if (vendor_module && vendor_module->setInteractive) {
        vendor_module->setInteractive(vendor_module, on);
    }
}

static void agsw09_powerHint(struct power_module *module, power_hint_t hint,
        void *data)
{
    if (hint == POWER_HINT_SET_PROFILE && data != NULL) {
        apply_profile(*(int *)data);
    }

    if (vendor_module && vendor_module->powerHint) {
        vendor_module->powerHint(vendor_module, hint, data);
    }
}

static void agsw09_setFeature(struct power_module *module, feature_t feature,
        int state)
{
    if (feature == POWER_FEATURE_SUPPORTED_PROFILES) {
        return;
    }
    if (vendor_has_feature_api() && vendor_module->setFeature) {
        vendor_module->setFeature(vendor_module, feature, state);
    }
}

static int agsw09_getFeature(struct power_module *module, feature_t feature)
{
    if (feature == POWER_FEATURE_SUPPORTED_PROFILES) {
        return 3;
    }
    if (vendor_has_feature_api() && vendor_module->getFeature) {
        return vendor_module->getFeature(vendor_module, feature);
    }
    return 0;
}

/* HAL 模块必须导出 HMI 符号（不能 static，否则 dlsym 找不到） */
struct power_module HAL_MODULE_INFO_SYM __attribute__((visibility("default"))) = {
    .common = {
        .tag = HARDWARE_MODULE_TAG,
        .module_api_version = POWER_MODULE_API_VERSION_0_3,
        .hal_api_version = HARDWARE_HAL_API_VERSION,
        .id = POWER_HARDWARE_MODULE_ID,
        .name = "AGS-W09 power HAL",
        .author = "The CyanogenMod Project",
    },
    .init = agsw09_init,
    .setInteractive = agsw09_setInteractive,
    .powerHint = agsw09_powerHint,
    .setFeature = agsw09_setFeature,
    .getFeature = agsw09_getFeature,
};
