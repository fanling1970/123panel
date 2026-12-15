<template>
    <DrawerPro
        v-model="drawerVisible"
        :header="$t('setting.baseTheme')"
        @close="handleClose"
        size="small"
    >
        <el-form ref="formRef" label-position="top" :model="form" @submit.prevent v-loading="loading">
            <el-row type="flex" justify="center">
                <el-col :span="22">
                    <el-form-item :label="$t('setting.primaryColor')">
                        <el-color-picker v-model="form.primaryColor" show-alpha />
                    </el-form-item>

                    <el-form-item :label="$t('setting.linkColor')">
                        <el-color-picker v-model="form.linkColor" show-alpha />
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
    isRestore?: boolean;
}

const form = reactive({
    primaryColor: '#005eeb',
    linkColor: '#005eeb',
});

const formRef = ref<FormInstance>();

const acceptParams = (params: DialogProps): void => {
    form.primaryColor = params.themeColor.light;
    form.linkColor = params.themeColor.light;
    drawerVisible.value = true;
};

const onSave = async (formEl: FormInstance | undefined) => {
    if (!formEl) return;
    await formEl.validate(async (valid) => {
        if (!valid) return;
        loading.value = true;
        if (isXpackOrEE.value) {
            const themeColor = {
                light: form.primaryColor,
                dark: form.primaryColor,
            };
            themeConfig.value.themeColor = JSON.stringify(themeColor);
            setPrimaryColor(form.primaryColor);
            MsgSuccess(i18n.global.t('commons.msg.operationSuccess'));
            loading.value = false;
            drawerVisible.value = false;
            emit('theme-change');
        }
    });
};

const onReSet = async () => {
    form.primaryColor = '#005eeb';
    form.linkColor = '#005eeb';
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

const handleClose = () => {
    drawerVisible.value = false;
};

defineExpose({
    acceptParams,
});
</script>

<style lang="scss" scoped>
</style>
