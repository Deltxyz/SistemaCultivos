<script setup lang="ts">
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '../../stores/auth'

const auth = useAuthStore()
const router = useRouter()

const email = ref('')
const password = ref('')
const loading = ref(false)
const error = ref('')
const showPass = ref(false)

async function handleLogin() {
  if (!email.value || !password.value) {
    error.value = 'Completa todos los campos.'
    return
  }
  loading.value = true
  error.value = ''
  try {
    await auth.signIn(email.value, password.value)
    router.push('/dashboard')
  } catch (e: unknown) {
    const msg = e instanceof Error ? e.message : String(e)
    if (msg.includes('Invalid login')) {
      error.value = 'Correo o contraseña incorrectos.'
    } else {
      error.value = msg
    }
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <div class="min-h-screen flex bg-gradient-to-br from-primary-50 via-white to-earth-50">
    <!-- Left panel -->
    <div class="hidden lg:flex lg:w-1/2 bg-gradient-to-br from-primary-700 to-primary-900 relative overflow-hidden">
      <img
        src="https://images.pexels.com/photos/1301856/pexels-photo-1301856.jpeg?auto=compress&cs=tinysrgb&w=1200"
        alt="Biohuerto"
        class="absolute inset-0 w-full h-full object-cover mix-blend-overlay opacity-30"
      />
      <div class="relative z-10 flex flex-col justify-center px-12 text-white">
        <div class="text-4xl mb-4">🌿</div>
        <h1 class="text-3xl font-bold mb-3 leading-tight">
          Ecosistema Digital<br />de Biohuertos Urbanos
        </h1>
        <p class="text-primary-200 text-base leading-relaxed max-w-sm">
          Gestiona tu producción agroecológica, monitorea tus cultivos y conecta con consumidores responsables.
        </p>
        <div class="mt-8 flex flex-col gap-3">
          <div class="flex items-center gap-3 text-primary-200 text-sm">
            <span class="text-lg">🌱</span>
            <span>Registro y seguimiento de cultivos</span>
          </div>
          <div class="flex items-center gap-3 text-primary-200 text-sm">
            <span class="text-lg">🔬</span>
            <span>Diagnóstico fitosanitario asistido por IA</span>
          </div>
          <div class="flex items-center gap-3 text-primary-200 text-sm">
            <span class="text-lg">🛒</span>
            <span>Comercialización directa al consumidor</span>
          </div>
          <div class="flex items-center gap-3 text-primary-200 text-sm">
            <span class="text-lg">♻️</span>
            <span>Trazabilidad agroecológica certificable</span>
          </div>
        </div>
        <div class="mt-10 text-xs text-primary-300 opacity-70">
          USAT · Escuela de Ingeniería de Sistemas y Computación · 2026
        </div>
      </div>
    </div>

    <!-- Right panel -->
    <div class="flex-1 flex items-center justify-center p-6">
      <div class="w-full max-w-sm">
        <!-- Mobile logo -->
        <div class="flex items-center gap-2 mb-8 lg:hidden">
          <span class="text-2xl">🌿</span>
          <span class="font-bold text-gray-900 text-lg">BioHuertos USAT</span>
        </div>

        <div class="mb-8">
          <h2 class="text-2xl font-bold text-gray-900">Bienvenido</h2>
          <p class="text-gray-500 text-sm mt-1">Inicia sesión en tu cuenta</p>
        </div>

        <div v-if="error" class="alert-error mb-4">
          <span>⚠️</span>
          <span>{{ error }}</span>
        </div>

        <form @submit.prevent="handleLogin" class="space-y-4">
          <div class="form-group">
            <label class="label">Correo electrónico</label>
            <input
              v-model="email"
              type="email"
              class="input"
              placeholder="tu@correo.com"
              autocomplete="email"
              required
            />
          </div>

          <div class="form-group">
            <label class="label">Contraseña</label>
            <div class="relative">
              <input
                v-model="password"
                :type="showPass ? 'text' : 'password'"
                class="input pr-10"
                placeholder="••••••••"
                autocomplete="current-password"
                required
              />
              <button
                type="button"
                class="absolute right-3 top-1/2 -translate-y-1/2 text-gray-400 hover:text-gray-600"
                @click="showPass = !showPass"
              >
                {{ showPass ? '🙈' : '👁️' }}
              </button>
            </div>
          </div>

          <button type="submit" class="btn-primary w-full py-2.5" :disabled="loading">
            <span v-if="loading">Iniciando sesión...</span>
            <span v-else>Iniciar sesión</span>
          </button>
        </form>

        <p class="text-center text-sm text-gray-500 mt-6">
          ¿No tienes cuenta?
          <router-link to="/registro" class="text-primary-600 font-medium hover:text-primary-700">
            Regístrate aquí
          </router-link>
        </p>
      </div>
    </div>
  </div>
</template>
