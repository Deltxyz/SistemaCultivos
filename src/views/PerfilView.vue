<script setup lang="ts">
import { ref, watch } from 'vue'
import { useAuthStore } from '../stores/auth'

const auth = useAuthStore()
const loading = ref(false)
const success = ref(false)
const error = ref('')

const form = ref({
  nombre: auth.profile?.nombre ?? '',
  apellidos: auth.profile?.apellidos ?? '',
  telefono: auth.profile?.telefono ?? '',
  direccion: auth.profile?.direccion ?? '',
  dni: auth.profile?.dni ?? '',
})

watch(() => auth.profile, (p) => {
  if (p) {
    form.value = {
      nombre: p.nombre,
      apellidos: p.apellidos,
      telefono: p.telefono,
      direccion: p.direccion,
      dni: p.dni,
    }
  }
})

async function save() {
  loading.value = true
  error.value = ''
  success.value = false
  try {
    await auth.updateProfile(form.value)
    success.value = true
    setTimeout(() => { success.value = false }, 3000)
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : String(e)
  } finally {
    loading.value = false
  }
}

const roleLabels: Record<string, string> = {
  productor: 'Productor',
  comprador: 'Comprador',
  admin: 'Administrador',
}
const roleColors: Record<string, string> = {
  productor: 'bg-primary-100 text-primary-700',
  comprador: 'bg-blue-100 text-blue-700',
  admin: 'bg-red-100 text-red-700',
}
</script>

<template>
  <div>
    <div class="page-header">
      <h1 class="page-title">Mi Perfil</h1>
      <p class="page-subtitle">Actualiza tu información personal</p>
    </div>

    <div class="max-w-2xl">
      <div class="card">
        <div class="card-header">
          <div class="flex items-center gap-4">
            <div class="w-14 h-14 rounded-2xl bg-primary-100 flex items-center justify-center text-2xl font-bold text-primary-700">
              {{ (form.nombre?.[0] ?? '?').toUpperCase() }}
            </div>
            <div>
              <div class="text-base font-semibold text-gray-900">{{ form.nombre }} {{ form.apellidos }}</div>
              <div class="text-sm text-gray-500">{{ auth.user?.email }}</div>
              <span
                v-if="auth.profile"
                class="text-xs px-2 py-0.5 rounded-full font-medium mt-1 inline-block"
                :class="roleColors[auth.profile.role]"
              >
                {{ roleLabels[auth.profile.role] }}
              </span>
            </div>
          </div>
        </div>

        <div class="card-body">
          <div v-if="success" class="alert-success mb-4">
            <span>✅</span>
            <span>Perfil actualizado correctamente.</span>
          </div>
          <div v-if="error" class="alert-error mb-4">
            <span>⚠️</span>
            <span>{{ error }}</span>
          </div>

          <form @submit.prevent="save" class="space-y-4">
            <div class="form-grid">
              <div class="form-group">
                <label class="label">Nombre *</label>
                <input v-model="form.nombre" type="text" class="input" required />
              </div>
              <div class="form-group">
                <label class="label">Apellidos *</label>
                <input v-model="form.apellidos" type="text" class="input" required />
              </div>
            </div>

            <div class="form-group">
              <label class="label">Correo electrónico</label>
              <input :value="auth.user?.email" type="email" class="input bg-gray-50" disabled />
              <p class="text-xs text-gray-400 mt-1">El correo no se puede cambiar.</p>
            </div>

            <div class="form-grid">
              <div class="form-group">
                <label class="label">Teléfono</label>
                <input v-model="form.telefono" type="tel" class="input" placeholder="+51 999 999 999" />
              </div>
              <div class="form-group">
                <label class="label">DNI</label>
                <input v-model="form.dni" type="text" class="input" placeholder="12345678" maxlength="8" />
              </div>
            </div>

            <div class="form-group">
              <label class="label">Dirección</label>
              <input v-model="form.direccion" type="text" class="input" placeholder="Calle, número, distrito" />
            </div>

            <div class="flex justify-end pt-2">
              <button type="submit" class="btn-primary" :disabled="loading">
                <span v-if="loading">Guardando...</span>
                <span v-else>Guardar cambios</span>
              </button>
            </div>
          </form>
        </div>
      </div>
    </div>
  </div>
</template>
