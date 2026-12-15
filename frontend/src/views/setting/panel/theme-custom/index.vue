<template>
    <DrawerPro
        v-model="drawerVisible"
        :header="$t('setting.customTheme')"
        @close="handleClose"
        size="small"
    >
        <el-form ref="formRef" label-position="top" :model="form" @submit.prevent v-loading="loading">
            <el-row type="flex" justify="center">
                <el-col :span="22">
                    <el-form-item :label="$t('setting.pageMode')">
                        <el-radio-group v-model="form.pageMode">
                            <el-radio value="light">{{ $t('setting.light') }}</el-radio>
                            <el-radio value="dark">{{ $t('setting.dark') }}</el-radio>
                            <el-radio value="solid">{{ $t('setting.solid') }}</el-radio>
                        </el-radio-group>
                    </el-form-item>

                    <el-form-item :label="$t('setting.brandColor')">
                        <el-color-picker v-model="form.brandColor" show-alpha />
                    </el-form-item>

                    <el-form-item :label="$t('setting.projectBgColor')">
                        <el-color-picker v-model="form.projectBgColor" show-alpha />
                    </el-form-item>

                    <el-form-item :label="$t('setting.mainBgColor')">
                        <el-color-picker v-model="form.mainBgColor" show-alpha />
                    </el-form-item>

                    <el-form-item :label="$t('setting.popupBgColor')">
                        <el-color-picker v-model="form.popupBgColor" show-alpha />
                    </el-form-item>

                    <el-form-item :label="$t('setting.baseTextColor')">
                        <el-color-picker v-model="form.baseTextColor" show-alpha />
                    </el-form-item>

                    <el-form-item :label="$t('setting.linkTextColor')">
                        <el-color-picker v-model="form.linkTextColor" show-alpha />
                    </el-form-item>
                </el-col>
            </el-row>
        </el-form>
        <template #footer>
            <span class="dialog-footer">
                <el-button @click="onReSet">{{ $t('commons.button.setDefault') }}</el-button>
                <el-button @click="drawerVisible = false">{{ $t('commons.button.cancel') }}</el-button>
                <el-button :disabled="loading" type="primary" @click="onSave(formRef)">
                    {{ $t('commons.button.confirm') }}
                </el-button>
            </span>
        </template>
    </DrawerPro>
</template>

<script lang="ts" setup>
import { ref, reactive } from 'vue';
import i18n from '@/lang';
import { MsgSuccess } from '@/utils/message';
import { FormInstance } from 'element-plus';
import { setPrimaryColor } from '@/utils/theme';
import { useGlobalStore } from '@/composables/useGlobalStore';

const { isXpackOrEE, themeConfig } = useGlobalStore();
const emit = defineEmits<(e: 'theme-change') => void>();

const drawerVisible = ref(false);
const loading = ref(false);

interface DialogProps {
    theme: string;
    themeColor: {
        light: string;
        dark: string;
    };
}

const form = reactive({
    pageMode: 'solid',
    brandColor: '#005eeb',
    projectBgColor: '',
    mainBgColor: '',
    popupBgColor: '',
    baseTextColor: '',
    linkTextColor: '',
});

const formRef = ref<FormInstance>();

const acceptParams = (params: DialogProps): void => {
    form.pageMode = 'solid';
    form.brandColor = params.themeColor.light;
    form.projectBgColor = lightenColor(params.themeColor.light, 0.95);
    form.mainBgColor = lightenColor(params.themeColor.light, 0.98);
    form.popupBgColor = lightenColor(params.themeColor.light, 0.99);
    form.baseTextColor = lightenColor(params.themeColor.light, 0.2);
    form.linkTextColor = lightenColor(params.themeColor.light, 0.4);
    drawerVisible.value = true;
};

const onSave = async (formEl: FormInstance | undefined) => {
    if (!formEl) return;
    await formEl.validate(async (valid) => {
        if (!valid) return;
        loading.value = true;
        if (isXpackOrEE.value) {
            const themeColor = {
                light: form.brandColor,
                dark: form.brandColor,
            };
            themeConfig.value.themeColor = JSON.stringify(themeColor);
            setPrimaryColor(form.brandColor);
            MsgSuccess(i18n.global.t('commons.msg.operationSuccess'));
            loading.value = false;
            drawerVisible.value = false;
            emit('theme-change');
        }
    });
};

const onReSet = async () => {
    form.pageMode = 'solid';
    form.brandColor = '#005eeb';
    form.projectBgColor = '#f0f0f5';
    form.mainBgColor = '#fafafa';
    form.popupBgColor = '#ffffff';
    form.baseTextColor = '#888888';
    form.linkTextColor = '#aaaaaa';
    if (isXpackOrEE.value) {
        const themeColor = {
            light: '#005eeb',
            dark: '#F0BE96',
        };
        themeConfig.value.themeColor = JSON.stringify(themeColor);
        setPrimaryColor('#005eeb');
        MsgSuccess(i18n.global.t('commons.msg.operationSuccess'));
        drawerVisible.value = false;
        emit('theme-change');
    }
};

const lightenColor = (hex: string, percent: number): string => {
    const num = parseInt(hex.replace('#', ''), 16);
    const r = Math.min(255, (num >> 16) + Math.round(255 * percent));
    const g = Math.min(255, ((num >> 8) & 0x00ff) + Math.round(255 * percent));
    const b = Math.min(255, (num & 0x0000ff) + Math.round(255 * percent));
    return '#' + ((1 << 24) + (r << 16) + (g << 8) + b).toString(16).slice(1);
};

const handleClose = () => {
    drawerVisible.value = false;
};

defineExpose({
    acceptParams,
});
</script>

<style lang="scss" scoped>
</style>
