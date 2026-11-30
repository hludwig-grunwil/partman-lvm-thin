# Helpers for the optional LVM thin provisioning layout.
#
# Thin provisioning is only used when the (preseed-only) question
# partman-auto-lvm/thin_pool is set to true. The thin pool is never
# over-committed: the sum of the thin LV sizes equals the pool data size.

THIN_POOL_NAME=thinpool

# Return true if the given recipe line describes a swap partition. Swap
# stays on a regular (thick) LV, as it needs its space fully allocated.
thin_is_swap() {
	echo "$1" | grep -q 'method{ *swap *}'
}

# Print the size of one physical extent of the given VG, in KiB.
thin_pe_size_k() {
	LC_ALL=C vgs -o vg_extent_size --units k --noheadings --nosuffix "$1" \
		| sed -e 's/^[[:space:]]*//; s/\..*//'
}

# Create the thin pool. The metadata LV and the spare metadata LV are
# allocated by LVM in addition to the data size, so the caller must have
# left room for them in the volume group.
# Arguments: VG name, number of extents for the pool data
thin_pool_create() {
	log-output -t partman-auto-lvm \
		lvcreate --type thin-pool -l "$2" -n "$THIN_POOL_NAME" "$1"
}

# Create a thin logical volume inside the pool.
# Arguments: VG name, LV name, size in extents
thin_lv_create() {
	local pe_k size_k
	pe_k="$(thin_pe_size_k "$1")"
	[ "$pe_k" ] || return 1
	size_k=$(($3 * $pe_k))
	log-output -t partman-auto-lvm \
		lvcreate --type thin --thinpool "$THIN_POOL_NAME" \
		-V "${size_k}k" -n "$2" "$1"
}
