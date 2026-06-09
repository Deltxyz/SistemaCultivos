<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { supabase } from '../../lib/supabase'
import type { CosechaPublicada } from '../../lib/types'

const cosechas = ref<(CosechaPublicada & { profiles?: { nombre: string; apellidos: string; telefono: string }; biohuertos?: { nombre: string; ubicacion: string } })[]>([])
const loading = ref(true)
const search = ref('')
const filterUnidad = ref('')
const selectedItem = ref<typeof cosechas.value[0] | null>(null)
const showDetail = ref(false)

const unidades = computed(() => [...new Set(cosechas.value.map(c => c.unidad))])

const filtered = computed(() => cosechas.value.filter(c => {
  const q = search.value.toLowerCase()
  if (q && !c.producto.toLowerCase().includes(q) && !(c.descripcion ?? '').toLowerCase().includes(q)) return false
  if (filterUnidad.value && c.unidad !== filterUnidad.value) return false
  return true
}))

// async function load() {
//   loading.value = true
//   const { data } = await supabase
//     .from('cosechas_publicadas')
//     .select('*, profiles(nombre, apellidos, telefono), biohuertos(nombre, ubicacion)')
//     .eq('disponible', true)
//     .order('created_at', { ascending: false })
//   cosechas.value = (data ?? []) as typeof cosechas.value
//   loading.value = false
// }

async function load() {
  loading.value = true
  
  const { data } = await supabase
    .from('cosechas_completas')  // Usar la vista
    .select('*')
    .order('created_at', { ascending: false })
  
  // Transformar al formato que espera tu componente
  cosechas.value = (data ?? []).map(item => ({
    ...item,
    profiles: {
      nombre: item.productor_nombre,
      apellidos: item.productor_apellidos,
      telefono: item.productor_telefono
    },
    biohuertos: {
      nombre: item.biohuerto_nombre,
      ubicacion: item.biohuerto_ubicacion
    }
  }))
  
  loading.value = false
}

function openDetail(item: typeof cosechas.value[0]) {
  selectedItem.value = item
  showDetail.value = true
}

function formatDate(d: string) {
  return new Date(d + 'T00:00:00').toLocaleDateString('es-PE', { day: '2-digit', month: 'long', year: 'numeric' })
}

function contactar(item: typeof cosechas.value[0]) {
  if (!item.contacto) return
  const msg = `Hola, vi tu cosecha de *${item.producto}* en BioHuertos USAT. ¿Está disponible?`
  if (item.contacto.match(/\d{9}/)) {
    window.open(`https://wa.me/51${item.contacto.replace(/\D/g, '')}?text=${encodeURIComponent(msg)}`)
  } else {
    window.location.href = `mailto:${item.contacto}?subject=Consulta sobre ${item.producto}&body=${msg}`
  }
}

onMounted(load)
</script>

<template>
  <div>
    <!-- Hero -->
    <div class="mb-8 rounded-2xl overflow-hidden relative">
      <img
        src="https://images.pexels.com/photos/1458694/pexels-photo-1458694.jpeg?auto=compress&cs=tinysrgb&w=1200"
        alt="Mercado"
        class="w-full h-44 object-cover"
      />
      <div class="absolute inset-0 bg-gradient-to-r from-primary-900/80 to-primary-700/40 flex items-center px-8">
        <div class="text-white">
          <h1 class="text-2xl font-bold mb-1">Mercado de Biohuertos</h1>
          <p class="text-primary-200 text-sm">Productos frescos y agroecológicos directo del productor</p>
        </div>
      </div>
    </div>

    <!-- Filters -->
    <div class="card mb-6">
      <div class="card-body flex flex-wrap gap-3 items-center">
        <div class="flex-1 min-w-48 relative">
          <span class="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400">🔍</span>
          <input v-model="search" type="text" class="input pl-9" placeholder="Buscar producto..." />
        </div>
        <select v-model="filterUnidad" class="input w-36">
          <option value="">Toda unidad</option>
          <option v-for="u in unidades" :key="u" :value="u">{{ u }}</option>
        </select>
        <span class="text-sm text-gray-500">{{ filtered.length }} producto{{ filtered.length !== 1 ? 's' : '' }}</span>
      </div>
    </div>

    <div v-if="loading" class="flex justify-center py-16 text-gray-400">
      <div class="text-center"><div class="text-4xl mb-2">🛒</div><div class="text-sm">Cargando productos...</div></div>
    </div>

    <div v-else-if="filtered.length === 0" class="empty-state">
      <div class="empty-icon">🥬</div>
      <div class="empty-title">No hay productos disponibles</div>
      <div class="empty-desc">Los productores publicarán sus cosechas pronto.</div>
    </div>

    <div v-else class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4">
      <div
        v-for="item in filtered"
        :key="item.id"
        class="card hover:shadow-lg transition-all duration-200 cursor-pointer group"
        @click="openDetail(item)"
      >
        <div class="h-44 bg-gradient-to-br from-primary-100 to-green-100 overflow-hidden relative">
          <img v-if="item.foto_url" :src="item.foto_url" :alt="item.producto" class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300" />
          <div v-else class="w-full h-full flex items-center justify-center">
            <span class="text-6xl">🥬</span>
          </div>
          <div class="absolute top-2 left-2">
            <span class="badge-green">Disponible</span>
          </div>
        </div>
        <div class="p-4">
          <h3 class="font-semibold text-gray-900 mb-1 group-hover:text-primary-700 transition-colors">{{ item.producto }}</h3>
          <div class="flex items-center gap-1 text-xs text-gray-500 mb-2">
            <span>📍</span>
            <span class="truncate">{{ item.biohuertos?.ubicacion || item.biohuertos?.nombre || 'Biohuerto local' }}</span>
          </div>
          <div class="flex items-center justify-between">
            <div>
              <span class="text-xs text-gray-500">{{ item.cantidad }} {{ item.unidad }}</span>
              <div v-if="item.precio_referencial" class="text-lg font-bold text-primary-600 leading-tight">
                S/ {{ item.precio_referencial.toFixed(2) }}
              </div>
              <div v-else class="text-sm text-gray-400">Precio a consultar</div>
            </div>
            <div class="text-xs text-gray-400">
              <div>Cosecha:</div>
              <div>{{ formatDate(item.fecha_cosecha) }}</div>
            </div>
          </div>
          <div class="mt-3 flex items-center gap-2">
            <div class="w-6 h-6 rounded-full bg-primary-100 flex items-center justify-center text-xs font-bold text-primary-700">
              {{ (item.profiles?.nombre?.[0] ?? '?').toUpperCase() }}
            </div>
            <span class="text-xs text-gray-500 truncate">
              {{ item.profiles ? `${item.profiles.nombre} ${item.profiles.apellidos}` : 'Productor' }}
            </span>
          </div>
        </div>
      </div>
    </div>

    <!-- Detail Modal -->
    <div v-if="showDetail && selectedItem" class="modal-overlay" @click.self="showDetail = false">
      <div class="modal modal-lg">
        <div class="modal-header">
          <h3 class="section-title">{{ selectedItem.producto }}</h3>
          <button class="text-gray-400 hover:text-gray-600 text-xl" @click="showDetail = false">✕</button>
        </div>
        <div class="modal-body">
          <!-- Image -->
          <div class="h-56 bg-gradient-to-br from-primary-100 to-green-100 rounded-xl overflow-hidden mb-4 flex items-center justify-center">
            <img v-if="selectedItem.foto_url" :src="selectedItem.foto_url" :alt="selectedItem.producto" class="w-full h-full object-cover" />
            <span v-else class="text-7xl">🥬</span>
          </div>

          <div class="space-y-4">
            <!-- Price & quantity -->
            <div class="flex items-center justify-between bg-primary-50 rounded-xl p-4">
              <div>
                <div class="text-sm text-gray-500">Cantidad disponible</div>
                <div class="text-xl font-bold text-gray-900">{{ selectedItem.cantidad }} {{ selectedItem.unidad }}</div>
              </div>
              <div class="text-right">
                <div class="text-sm text-gray-500">Precio referencial</div>
                <div v-if="selectedItem.precio_referencial" class="text-2xl font-bold text-primary-600">
                  S/ {{ selectedItem.precio_referencial.toFixed(2) }}
                </div>
                <div v-else class="text-base text-gray-400">A consultar</div>
              </div>
            </div>

            <!-- Info -->
            <div class="grid grid-cols-2 gap-3">
              <div class="bg-gray-50 rounded-lg p-3">
                <div class="text-xs text-gray-500 mb-1">📅 Fecha de cosecha</div>
                <div class="text-sm font-medium text-gray-800">{{ formatDate(selectedItem.fecha_cosecha) }}</div>
              </div>
              <div class="bg-gray-50 rounded-lg p-3">
                <div class="text-xs text-gray-500 mb-1">📍 Biohuerto</div>
                <div class="text-sm font-medium text-gray-800">{{ selectedItem.biohuertos?.nombre ?? 'No especificado' }}</div>
              </div>
            </div>

            <div v-if="selectedItem.descripcion" class="bg-gray-50 rounded-xl p-4">
              <div class="text-xs font-semibold text-gray-500 mb-2 uppercase tracking-wide">Descripción</div>
              <div class="text-sm text-gray-700">{{ selectedItem.descripcion }}</div>
            </div>

            <!-- Producer -->
            <div class="bg-primary-50 rounded-xl p-4">
              <div class="text-xs font-semibold text-gray-500 mb-3 uppercase tracking-wide">Productor</div>
              <div class="flex items-center gap-3">
                <div class="w-10 h-10 rounded-full bg-primary-200 flex items-center justify-center font-bold text-primary-700">
                  {{ (selectedItem.profiles?.nombre?.[0] ?? '?').toUpperCase() }}
                </div>
                <div>
                  <div class="font-medium text-gray-900">
                    {{ selectedItem.profiles ? `${selectedItem.profiles.nombre} ${selectedItem.profiles.apellidos}` : 'Productor' }}
                  </div>
                  <div v-if="selectedItem.biohuertos?.ubicacion" class="text-xs text-gray-500">📍 {{ selectedItem.biohuertos.ubicacion }}</div>
                </div>
              </div>
            </div>
          </div>
        </div>
        <div class="modal-footer">
          <button class="btn-secondary" @click="showDetail = false">Cerrar</button>
          <button
            v-if="selectedItem.contacto"
            class="btn-primary"
            @click="contactar(selectedItem)"
          >
            📞 Contactar productor
          </button>
          <div v-else class="text-sm text-gray-400 self-center">Sin medio de contacto</div>
        </div>
      </div>
    </div>
  </div>
</template>
