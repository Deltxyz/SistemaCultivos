<script setup lang="ts">
import { useAuthStore } from './stores/auth'

const auth = useAuthStore()
</script>

<template>
  <div v-if="auth.loading" class="min-h-screen flex items-center justify-center bg-white">
    <div class="text-center">
      <div class="w-16 h-16 rounded-2xl bg-primary-100 flex items-center justify-center text-3xl mx-auto mb-4">
        🌿
      </div>
      <div class="text-base font-semibold text-gray-700">BioHuertos Urbanos</div>
      <div class="text-sm text-gray-400 mt-1">Cargando...</div>
    </div>
  </div>
  <router-view v-else />
</template>
