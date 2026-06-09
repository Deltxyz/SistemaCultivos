<script setup lang="ts">
import { ref, onMounted, computed } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '../stores/auth'
import { supabase } from '../lib/supabase'
import type { Biohuerto, Cultivo, Alerta, CosechaPublicada } from '../lib/types'

const auth = useAuthStore()
const router = useRouter()
const loading = ref(true)

const biohuertos = ref<Biohuerto[]>([])
const cultivos = ref<Cultivo[]>([])
const alertas = ref<Alerta[]>([])
const cosechas = ref<CosechaPublicada[]>([])
const totalUsers = ref(0)

const activeCultivos = computed(() => cultivos.value.filter(c => c.activo && c.etapa !== 'finalizado'))
const pendingAlertas = computed(() => alertas.value.filter(a => !a.completada))
const proximasAlertas = computed(() => pendingAlertas.value.slice(0, 4))
const proximasCosechas = computed(() =>
  cultivos.value
    .filter(c => c.fecha_cosecha_estimada && c.activo)
    .sort((a, b) => (a.fecha_cosecha_estimada ?? '') > (b.fecha_cosecha_estimada ?? '') ? 1 : -1)
    .slice(0, 4)
)

async function loadData() {
  loading.value = true
  try {
    if (auth.isProductor || auth.isAdmin) {
      const [bResult, cResult, aResult, chResult] = await Promise.all([
        supabase.from('biohuertos').select('*').order('created_at', { ascending: false }),
        supabase.from('cultivos').select('*, biohuertos(nombre)').order('created_at', { ascending: false }),
        supabase.from('alertas').select('*, biohuertos(nombre)').order('fecha_programada'),
        supabase.from('cosechas_publicadas').select('*').eq('disponible', true),
      ])
      biohuertos.value = (bResult.data ?? []) as Biohuerto[]
      cultivos.value = (cResult.data ?? []) as unknown as Cultivo[]
      alertas.value = (aResult.data ?? []) as unknown as Alerta[]
      cosechas.value = (chResult.data ?? []) as CosechaPublicada[]
    }
    if (auth.isAdmin) {
      const { count } = await supabase.from('profiles').select('*', { count: 'exact', head: true })
      totalUsers.value = count ?? 0
    }
    if (auth.isComprador) {
      // const { data } = await supabase.from('cosechas_publicadas').select('*, profiles(nombre, apellidos), biohuertos(nombre)').eq('disponible', true).order('created_at', { ascending: false }).limit(6)
      const { data } = await supabase.from('cosechas_completas')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(6)
      cosechas.value = (data ?? []) as unknown as CosechaPublicada[]
    }
  } finally {
    loading.value = false
  }
}

function prioridadClass(p: string) {
  if (p === 'alta') return 'badge-red'
  if (p === 'media') return 'badge-yellow'
  return 'badge-gray'
}

function tipoAlertaIcon(tipo: string) {
  const icons: Record<string, string> = {
    riego: '💧', fertilizacion: '🌿', control_preventivo: '🔍',
    cosecha: '🥬', rotacion: '🔄', otro: '📌'
  }
  return icons[tipo] ?? '📌'
}

function formatDate(d: string | null) {
  if (!d) return '-'
  return new Date(d).toLocaleDateString('es-PE', { day: '2-digit', month: 'short' })
}

onMounted(loadData)
</script>

<template>
  <div>
    <!-- Header -->
    <div class="page-header flex items-center justify-between">
      <div>
        <h1 class="page-title">
          ¡Hola, {{ auth.profile?.nombre || 'Usuario' }}! 👋
        </h1>
        <p class="page-subtitle">Resumen de tu ecosistema digital</p>
      </div>
    </div>

    <div v-if="loading" class="flex items-center justify-center py-20 text-gray-400">
      <div class="text-center">
        <div class="text-4xl mb-2">🌱</div>
        <div class="text-sm">Cargando...</div>
      </div>
    </div>

    <template v-else>
      <!-- PRODUCTOR DASHBOARD -->
      <template v-if="auth.isProductor || auth.isAdmin">
        <!-- Stats -->
        <div class="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
          <div class="stat-card">
            <div class="w-12 h-12 rounded-xl bg-primary-100 flex items-center justify-center text-2xl flex-shrink-0">🌿</div>
            <div>
              <div class="text-2xl font-bold text-gray-900">{{ biohuertos.length }}</div>
              <div class="text-xs text-gray-500">Biohuertos</div>
            </div>
          </div>
          <div class="stat-card">
            <div class="w-12 h-12 rounded-xl bg-green-100 flex items-center justify-center text-2xl flex-shrink-0">🌱</div>
            <div>
              <div class="text-2xl font-bold text-gray-900">{{ activeCultivos.length }}</div>
              <div class="text-xs text-gray-500">Cultivos activos</div>
            </div>
          </div>
          <div class="stat-card">
            <div class="w-12 h-12 rounded-xl bg-earth-100 flex items-center justify-center text-2xl flex-shrink-0">🔔</div>
            <div>
              <div class="text-2xl font-bold text-gray-900">{{ pendingAlertas.length }}</div>
              <div class="text-xs text-gray-500">Alertas pendientes</div>
            </div>
          </div>
          <div class="stat-card">
            <div class="w-12 h-12 rounded-xl bg-blue-100 flex items-center justify-center text-2xl flex-shrink-0">🥬</div>
            <div>
              <div class="text-2xl font-bold text-gray-900">{{ cosechas.length }}</div>
              <div class="text-xs text-gray-500">Cosechas publicadas</div>
            </div>
          </div>
        </div>

        <!-- Admin stats row -->
        <div v-if="auth.isAdmin" class="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
          <div class="stat-card">
            <div class="w-12 h-12 rounded-xl bg-red-100 flex items-center justify-center text-2xl flex-shrink-0">👥</div>
            <div>
              <div class="text-2xl font-bold text-gray-900">{{ totalUsers }}</div>
              <div class="text-xs text-gray-500">Usuarios registrados</div>
            </div>
          </div>
        </div>

        <!-- Content grid -->
        <div class="grid grid-cols-1 lg:grid-cols-2 gap-6">
          <!-- Proximas alertas -->
          <div class="card">
            <div class="card-header">
              <h3 class="section-title">Alertas pendientes</h3>
              <button class="btn-secondary btn-sm" @click="router.push('/alertas')">Ver todas</button>
            </div>
            <div v-if="proximasAlertas.length === 0" class="empty-state py-8">
              <div class="empty-icon">🔔</div>
              <div class="empty-title">Sin alertas pendientes</div>
            </div>
            <div v-else class="divide-y divide-gray-50">
              <div v-for="alerta in proximasAlertas" :key="alerta.id" class="flex items-center gap-3 px-6 py-3">
                <span class="text-xl flex-shrink-0">{{ tipoAlertaIcon(alerta.tipo) }}</span>
                <div class="flex-1 min-w-0">
                  <div class="text-sm font-medium text-gray-800 truncate">{{ alerta.titulo }}</div>
                  <div class="text-xs text-gray-400">{{ formatDate(alerta.fecha_programada) }}</div>
                </div>
                <span :class="prioridadClass(alerta.prioridad)">{{ alerta.prioridad }}</span>
              </div>
            </div>
          </div>

          <!-- Proximas cosechas -->
          <div class="card">
            <div class="card-header">
              <h3 class="section-title">Próximas cosechas</h3>
              <button class="btn-secondary btn-sm" @click="router.push('/cultivos')">Ver cultivos</button>
            </div>
            <div v-if="proximasCosechas.length === 0" class="empty-state py-8">
              <div class="empty-icon">🌱</div>
              <div class="empty-title">Sin cosechas próximas</div>
              <div class="empty-desc">Registra cultivos para ver sus fechas.</div>
            </div>
            <div v-else class="divide-y divide-gray-50">
              <div v-for="cultivo in proximasCosechas" :key="cultivo.id" class="flex items-center gap-3 px-6 py-3">
                <div class="w-9 h-9 rounded-lg bg-primary-100 flex items-center justify-center text-sm font-bold text-primary-700 flex-shrink-0">
                  {{ cultivo.especie[0]?.toUpperCase() }}
                </div>
                <div class="flex-1 min-w-0">
                  <div class="text-sm font-medium text-gray-800 truncate">{{ cultivo.especie }}</div>
                  <div class="text-xs text-gray-400">{{ (cultivo as any).biohuertos?.nombre ?? '-' }}</div>
                </div>
                <div class="text-xs font-medium text-primary-600 bg-primary-50 px-2 py-1 rounded-lg">
                  {{ formatDate(cultivo.fecha_cosecha_estimada) }}
                </div>
              </div>
            </div>
          </div>
        </div>

        <!-- Quick actions -->
        <div class="mt-6 card">
          <div class="card-header">
            <h3 class="section-title">Acciones rápidas</h3>
          </div>
          <div class="card-body grid grid-cols-2 sm:grid-cols-4 gap-3">
            <button class="flex flex-col items-center gap-2 p-4 rounded-xl bg-primary-50 hover:bg-primary-100 transition-colors text-center cursor-pointer" @click="router.push('/biohuertos')">
              <span class="text-2xl">🌿</span>
              <span class="text-xs font-medium text-primary-700">Nuevo biohuerto</span>
            </button>
            <button class="flex flex-col items-center gap-2 p-4 rounded-xl bg-green-50 hover:bg-green-100 transition-colors text-center cursor-pointer" @click="router.push('/cultivos')">
              <span class="text-2xl">🌱</span>
              <span class="text-xs font-medium text-green-700">Nuevo cultivo</span>
            </button>
            <button class="flex flex-col items-center gap-2 p-4 rounded-xl bg-earth-50 hover:bg-earth-100 transition-colors text-center cursor-pointer" @click="router.push('/diagnostico')">
              <span class="text-2xl">🔬</span>
              <span class="text-xs font-medium text-earth-700">Diagnóstico IA</span>
            </button>
            <button class="flex flex-col items-center gap-2 p-4 rounded-xl bg-blue-50 hover:bg-blue-100 transition-colors text-center cursor-pointer" @click="router.push('/cosechas')">
              <span class="text-2xl">🥬</span>
              <span class="text-xs font-medium text-blue-700">Publicar cosecha</span>
            </button>
          </div>
        </div>
      </template>

      <!-- COMPRADOR DASHBOARD -->
      <template v-if="auth.isComprador">
        <div class="mb-6">
          <div class="card overflow-hidden">
            <div class="bg-gradient-to-r from-primary-600 to-primary-800 px-6 py-8 text-white">
              <div class="text-3xl mb-2">🛒</div>
              <h2 class="text-xl font-bold mb-1">Mercado de Biohuertos</h2>
              <p class="text-primary-200 text-sm">Descubre productos frescos y agroecológicos directamente de productores locales.</p>
              <button class="mt-4 btn bg-white text-primary-700 hover:bg-primary-50" @click="router.push('/mercado')">
                Explorar el mercado →
              </button>
            </div>
          </div>
        </div>

        <div>
          <h3 class="section-title mb-4">Cosechas disponibles recientes</h3>
          <div v-if="cosechas.length === 0" class="empty-state">
            <div class="empty-icon">🥬</div>
            <div class="empty-title">No hay cosechas disponibles</div>
            <div class="empty-desc">Los productores publicarán pronto.</div>
          </div>
          <div v-else class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
            <div
              v-for="cosecha in cosechas.slice(0, 6)"
              :key="cosecha.id"
              class="card hover:shadow-md transition-shadow cursor-pointer"
              @click="router.push('/mercado')"
            >
              <div class="h-36 bg-gradient-to-br from-primary-100 to-green-100 flex items-center justify-center">
                <img v-if="cosecha.foto_url" :src="cosecha.foto_url" class="h-full w-full object-cover" :alt="cosecha.producto" />
                <span v-else class="text-5xl">🥬</span>
              </div>
              <div class="p-4">
                <div class="text-sm font-semibold text-gray-900">{{ cosecha.producto }}</div>
                <div class="text-xs text-gray-500 mt-1">{{ cosecha.cantidad }} {{ cosecha.unidad }}</div>
                <div v-if="cosecha.precio_referencial" class="text-sm font-bold text-primary-600 mt-2">
                  S/ {{ cosecha.precio_referencial.toFixed(2) }}
                </div>
              </div>
            </div>
          </div>
        </div>
      </template>
    </template>
  </div>
</template>
