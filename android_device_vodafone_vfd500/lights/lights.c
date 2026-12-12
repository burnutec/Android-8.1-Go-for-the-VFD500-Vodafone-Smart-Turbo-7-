/*
 * Lights HAL for the VFD 500 (Vodafone Smart Turbo 7)
 *
 * The phone has a single white notification LED on a PMIC ISINK, exposed by
 * the kernel as /sys/class/leds/red. Nokia's lights.mt6737m drives an RGB LED,
 * so colours without a red component (green "battery full", blue/cyan app
 * notifications) never lit it. Here every colour lights the white LED at the
 * brightness of its strongest component; blinking uses the kernel timer trigger.
 *
 * Licensed under the Apache License, Version 2.0
 */
#define LOG_TAG "lights.vfd500"
#define LOG_NDEBUG 0

#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <log/log.h>
#include <hardware/lights.h>

#define LED        "/sys/class/leds/red/"
#define BACKLIGHT  "/sys/class/leds/lcd-backlight/brightness"
#define BUTTONS    "/sys/class/leds/button-backlight/brightness"

static pthread_mutex_t g_lock = PTHREAD_MUTEX_INITIALIZER;
static struct light_state_t g_notification;
static struct light_state_t g_battery;
static struct light_state_t g_attention;

static int write_str(const char *path, const char *s)
{
    int fd = open(path, O_WRONLY);
    if (fd < 0) {
        ALOGE("open %s: %s", path, strerror(errno));
        return -errno;
    }
    int r = write(fd, s, strlen(s));
    close(fd);
    return r < 0 ? -errno : 0;
}

static int write_int(const char *path, int v)
{
    char buf[16];
    snprintf(buf, sizeof(buf), "%d\n", v);
    return write_str(path, buf);
}

static int rgb_to_level(unsigned int color)
{
    int r = (color >> 16) & 0xff, g = (color >> 8) & 0xff, b = color & 0xff;
    int m = r > g ? r : g;
    return m > b ? m : b;
}

static int is_lit(const struct light_state_t *s)
{
    return s && (s->color & 0x00ffffff);
}

/* LCD: Android passes ARGB; use luminance like AOSP */
static int set_backlight(struct light_device_t *dev, const struct light_state_t *s)
{
    (void)dev;
    unsigned int c = s->color & 0x00ffffff;
    int v = ((77 * ((c >> 16) & 0xff)) + (150 * ((c >> 8) & 0xff)) + (29 * (c & 0xff))) >> 8;
    pthread_mutex_lock(&g_lock);
    int r = write_int(BACKLIGHT, v);
    pthread_mutex_unlock(&g_lock);
    return r;
}

static int set_buttons(struct light_device_t *dev, const struct light_state_t *s)
{
    (void)dev;
    (void)s;
    return 0; /* no button backlight on this phone */
}

/* priority: attention > notification > battery */
static int apply_led_locked(void)
{
    const struct light_state_t *s = &g_battery;
    if (is_lit(&g_notification)) s = &g_notification;
    if (is_lit(&g_attention))    s = &g_attention;

    int level = is_lit(s) ? rgb_to_level(s->color) : 0;
    ALOGI("led: notif=%08x batt=%08x attn=%08x -> level=%d flash=%d on=%d off=%d",
          g_notification.color, g_battery.color, g_attention.color, level,
          s->flashMode, s->flashOnMS, s->flashOffMS);
    if (level == 0) {
        write_str(LED "trigger", "none");
        return write_int(LED "brightness", 0);
    }
    if (s->flashMode != LIGHT_FLASH_NONE && s->flashOnMS > 0 && s->flashOffMS > 0) {
        /* The timer trigger recreates delay_on/off owned by root; if we can't
         * write them (HAL runs as system), fall back to a solid LED. */
        write_int(LED "brightness", level);
        if (write_str(LED "trigger", "timer") == 0 &&
            write_int(LED "delay_on", s->flashOnMS) == 0 &&
            write_int(LED "delay_off", s->flashOffMS) == 0)
            return 0;
        write_str(LED "trigger", "none");
        return write_int(LED "brightness", level);
    }
    write_str(LED "trigger", "none");
    return write_int(LED "brightness", level);
}

static int set_notification(struct light_device_t *dev, const struct light_state_t *s)
{
    (void)dev;
    pthread_mutex_lock(&g_lock);
    g_notification = *s;
    int r = apply_led_locked();
    pthread_mutex_unlock(&g_lock);
    return r;
}

static int set_battery(struct light_device_t *dev, const struct light_state_t *s)
{
    (void)dev;
    pthread_mutex_lock(&g_lock);
    g_battery = *s;
    int r = apply_led_locked();
    pthread_mutex_unlock(&g_lock);
    return r;
}

static int set_attention(struct light_device_t *dev, const struct light_state_t *s)
{
    (void)dev;
    pthread_mutex_lock(&g_lock);
    g_attention = *s;
    int r = apply_led_locked();
    pthread_mutex_unlock(&g_lock);
    return r;
}

static int close_lights(struct light_device_t *dev)
{
    free(dev);
    return 0;
}



static int open_lights(const struct hw_module_t *module, const char *name, struct hw_device_t **device)
{
    int (*set)(struct light_device_t *, const struct light_state_t *);

    if (!strcmp(LIGHT_ID_BACKLIGHT, name))          set = set_backlight;
    else if (!strcmp(LIGHT_ID_BUTTONS, name))       set = set_buttons;
    else if (!strcmp(LIGHT_ID_NOTIFICATIONS, name)) set = set_notification;
    else if (!strcmp(LIGHT_ID_BATTERY, name))       set = set_battery;
    else if (!strcmp(LIGHT_ID_ATTENTION, name))     set = set_attention;
    else return -EINVAL;

    struct light_device_t *dev = calloc(1, sizeof(*dev));
    if (!dev) return -ENOMEM;
    dev->common.tag = HARDWARE_DEVICE_TAG;
    dev->common.version = 0;
    dev->common.module = (struct hw_module_t *)module;
    dev->common.close = (int (*)(struct hw_device_t *))close_lights;
    dev->set_light = set;
    *device = (struct hw_device_t *)dev;
    return 0;
}

static struct hw_module_methods_t lights_methods = { .open = open_lights };

struct hw_module_t HAL_MODULE_INFO_SYM = {
    .tag = HARDWARE_MODULE_TAG,
    .version_major = 1,
    .version_minor = 0,
    .id = LIGHTS_HARDWARE_MODULE_ID,
    .name = "VFD500 lights (single white LED)",
    .author = "VFD500 port",
    .methods = &lights_methods,
};
