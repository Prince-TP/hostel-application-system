<?php

use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schema;
use App\Models\User;

Artisan::command('hostel:about', function (): void {
    $this->info('Smart Hostel Management System API is ready.');
})->purpose('Display Smart Hostel application information');

Artisan::command('hostel:create-admin', function (): int {
    $name = $this->ask('Administrator name');
    $email = strtolower((string) $this->ask('Administrator email'));
    $password = $this->secret('Administrator password (minimum 12 characters)');

    if (!$name || !filter_var($email, FILTER_VALIDATE_EMAIL) || strlen((string) $password) < 12) {
        $this->error('Enter a name, a valid email address, and a password of at least 12 characters.');
        return 1;
    }
    if (User::where('email', $email)->exists()) {
        $this->error('That email address already belongs to an account.');
        return 1;
    }

    User::create(['name' => $name, 'email' => $email, 'password' => Hash::make($password), 'role' => 'admin', 'status' => 'active']);
    $this->info('Administrator account created. Sign in using the email and password entered above.');

    return 0;
})->purpose('Create an administrator without a hardcoded default password');

Artisan::command('hostel:import-legacy', function (): int {
    $legacy = DB::connection('legacy');
    $sourceHas = fn (string $table): bool => Schema::connection('legacy')->hasTable($table);
    if (!$sourceHas('users') || !$sourceHas('hostels') || !$sourceHas('rooms')) {
        $this->error('The configured legacy database does not contain the expected HostelHub tables.');
        return 1;
    }

    if (DB::table('users')->exists() || DB::table('hostels')->exists() || DB::table('rooms')->exists()) {
        $this->error('Import only into a fresh target database to avoid duplicate or conflicting records.');
        return 1;
    }

    $decodeJson = static function ($value): ?array {
        if (!$value) {
            return null;
        }
        $decoded = is_string($value) ? json_decode($value, true) : $value;
        return is_array($decoded) ? $decoded : null;
    };

    $userIdMap = [];
    $assignmentIdMap = [];
    DB::transaction(function () use ($legacy, $sourceHas, $decodeJson, &$userIdMap, &$assignmentIdMap): void {
        foreach ($legacy->table('users')->orderBy('id')->get() as $row) {
            $userIdMap[$row->id] = $row->id;
            DB::table('users')->insertOrIgnore([
                'id' => $row->id,
                'name' => $row->full_name,
                'email' => $row->email,
                'password' => $row->password_hash,
                'role' => 'student',
                'status' => in_array($row->status, ['active', 'suspended'], true) ? $row->status : 'active',
                'phone' => $row->phone,
                'gender' => $row->gender,
                'course' => $row->course,
                'department' => $row->department,
                'year_of_study' => $row->year_of_study ?: null,
                'registration_number' => $row->reg_number,
                'date_of_birth' => $row->date_of_birth,
                'nationality' => $row->nationality,
                'last_login_at' => $row->last_login,
                'created_at' => $row->created_at,
                'updated_at' => $row->updated_at,
            ]);
        }

        if ($sourceHas('admins')) {
            foreach ($legacy->table('admins')->orderBy('id')->get() as $row) {
                $role = $row->role === 'manager' ? 'manager' : 'admin';
                $existingId = DB::table('users')->where('email', $row->email)->value('id');
                $newId = $existingId ?: DB::table('users')->insertGetId([
                    'name' => $row->name,
                    'email' => $row->email,
                    'password' => $row->password_hash,
                    'role' => $role,
                    'status' => in_array($row->status, ['active', 'suspended'], true) ? $row->status : 'active',
                    'created_at' => $row->created_at,
                    'updated_at' => $row->created_at,
                ]);
                $userIdMap['admin:'.$row->id] = $newId;
            }
        }

        foreach ($legacy->table('hostels')->orderBy('id')->get() as $row) {
            DB::table('hostels')->insertOrIgnore([
                'id' => $row->id,
                'name' => $row->name,
                'type' => in_array($row->type, ['male', 'female', 'mixed'], true) ? $row->type : 'mixed',
                'location' => $row->location,
                'description' => property_exists($row, 'description') ? $row->description : null,
                'warden_name' => $row->warden_name,
                'warden_phone' => property_exists($row, 'warden_phone') ? $row->warden_phone : null,
                'total_capacity' => $row->total_capacity,
                'amenities' => $decodeJson($row->amenities ?? null) ? json_encode($decodeJson($row->amenities)) : null,
                'status' => in_array($row->status, ['active', 'inactive'], true) ? $row->status : 'active',
                'created_at' => $row->created_at,
                'updated_at' => $row->updated_at ?? $row->created_at,
            ]);
        }

        foreach ($legacy->table('rooms')->orderBy('id')->get() as $row) {
            DB::table('rooms')->insertOrIgnore([
                'id' => $row->id,
                'hostel_id' => $row->hostel_id,
                'room_number' => $row->room_number,
                'floor' => $row->floor,
                'type' => in_array($row->type, ['single', 'double', 'triple', 'quad', 'suite'], true) ? $row->type : 'single',
                'capacity' => $row->capacity,
                'current_occupancy' => $row->current_occupancy,
                'price_per_semester' => $row->price_per_semester,
                'status' => in_array($row->status, ['available', 'full', 'maintenance'], true) ? $row->status : 'available',
                'amenities' => $decodeJson($row->amenities) ? json_encode($decodeJson($row->amenities)) : null,
                'created_at' => $row->created_at,
                'updated_at' => $row->updated_at,
            ]);
        }

        if ($sourceHas('applications')) {
            foreach ($legacy->table('applications')->orderBy('id')->get() as $row) {
                DB::table('applications')->insertOrIgnore([
                    'id' => $row->id,
                    'user_id' => $userIdMap[$row->user_id] ?? $row->user_id,
                    'hostel_id' => $row->hostel_id,
                    'room_id' => $row->room_id,
                    'academic_year' => $row->academic_year,
                    'semester' => $row->semester,
                    'reason' => $row->reason,
                    'special_needs' => $row->special_needs,
                    'emergency_contact' => $row->emergency_contact,
                    'emergency_phone' => $row->emergency_phone,
                    'status' => in_array($row->status, ['pending', 'approved', 'rejected', 'waitlisted', 'cancelled'], true) ? $row->status : 'pending',
                    'reviewed_by' => isset($row->reviewed_by) ? ($userIdMap['admin:'.$row->reviewed_by] ?? null) : null,
                    'reviewed_at' => $row->reviewed_at,
                    'admin_comments' => property_exists($row, 'admin_comments') ? $row->admin_comments : null,
                    'created_at' => $row->applied_at,
                    'updated_at' => $row->updated_at,
                ]);
            }
        }

        if ($sourceHas('room_assignments')) {
            $importedApplicationIds = [];
            foreach ($legacy->table('room_assignments')->orderBy('id')->get() as $row) {
                $applicationId = $row->application_id;
                if ($applicationId && in_array($applicationId, $importedApplicationIds, true)) {
                    $applicationId = null;
                }
                $bookingId = DB::table('bookings')->insertGetId([
                    'application_id' => $applicationId,
                    'user_id' => $userIdMap[$row->user_id] ?? $row->user_id,
                    'room_id' => $row->room_id,
                    'academic_year' => $row->academic_year ?: 'Legacy',
                    'semester' => $row->semester ?: '1',
                    'check_in_date' => property_exists($row, 'check_in_date') ? $row->check_in_date : null,
                    'check_out_date' => null,
                    'status' => $row->status === 'active' ? 'confirmed' : ($row->status === 'vacated' ? 'vacated' : 'completed'),
                    'created_at' => $row->assigned_at,
                    'updated_at' => $row->assigned_at,
                ]);
                $assignmentIdMap[$row->id] = $bookingId;
                if ($applicationId) {
                    $importedApplicationIds[] = $applicationId;
                }
            }
        }

        if ($sourceHas('payments')) {
            foreach ($legacy->table('payments')->orderBy('id')->get() as $row) {
                $bookingId = DB::table('bookings')->where('user_id', $userIdMap[$row->user_id] ?? $row->user_id)
                    ->where('room_id', $row->room_id)->orderByDesc('id')->value('id');
                DB::table('payments')->insertOrIgnore([
                    'id' => $row->id,
                    'user_id' => $userIdMap[$row->user_id] ?? $row->user_id,
                    'booking_id' => $bookingId,
                    'amount' => $row->amount,
                    'payment_method' => $row->payment_method,
                    'transaction_ref' => $row->transaction_ref,
                    'academic_year' => $row->academic_year,
                    'semester' => $row->semester,
                    'payment_date' => $row->payment_date,
                    'status' => in_array($row->status, ['pending', 'verified', 'rejected'], true) ? $row->status : 'pending',
                    'notes' => $row->notes,
                    'verified_by' => isset($row->verified_by) ? ($userIdMap['admin:'.$row->verified_by] ?? null) : null,
                    'verified_at' => $row->verified_at,
                    'created_at' => $row->created_at,
                    'updated_at' => $row->created_at,
                ]);
            }
        }

        if ($sourceHas('notifications')) {
            foreach ($legacy->table('notifications')->orderBy('id')->get() as $row) {
                DB::table('notifications')->insertOrIgnore([
                    'id' => $row->id,
                    'user_id' => $row->user_id ? ($userIdMap[$row->user_id] ?? null) : null,
                    'title' => $row->title,
                    'message' => $row->message,
                    'type' => $row->type,
                    'is_read' => $row->is_read,
                    'is_broadcast' => $row->is_broadcast,
                    'action_url' => $row->action_url,
                    'created_at' => $row->created_at,
                    'read_at' => $row->read_at,
                ]);
            }
        }

        if ($sourceHas('complaints')) {
            foreach ($legacy->table('complaints')->orderBy('id')->get() as $row) {
                DB::table('complaints')->insertOrIgnore([
                    'id' => $row->id,
                    'user_id' => $userIdMap[$row->user_id] ?? $row->user_id,
                    'hostel_id' => $row->hostel_id,
                    'room_id' => $row->room_id,
                    'category' => $row->category,
                    'title' => $row->title,
                    'description' => $row->description,
                    'priority' => in_array($row->priority, ['low', 'medium', 'high'], true) ? $row->priority : 'medium',
                    'status' => in_array($row->status, ['pending', 'in_progress', 'resolved', 'rejected'], true) ? $row->status : 'pending',
                    'admin_remarks' => $row->admin_remarks,
                    'resolved_by' => isset($row->resolved_by) ? ($userIdMap['admin:'.$row->resolved_by] ?? null) : null,
                    'resolved_at' => $row->resolved_at,
                    'created_at' => $row->created_at,
                    'updated_at' => $row->created_at,
                ]);
            }
        }

        if ($sourceHas('vacate_requests')) {
            foreach ($legacy->table('vacate_requests')->orderBy('id')->get() as $row) {
                $bookingId = $assignmentIdMap[$row->assignment_id] ?? null;
                if (!$bookingId) {
                    continue;
                }
                DB::table('vacate_requests')->insertOrIgnore([
                    'id' => $row->id,
                    'user_id' => $userIdMap[$row->user_id] ?? $row->user_id,
                    'booking_id' => $bookingId,
                    'vacate_date' => $row->vacate_date,
                    'reason' => $row->reason,
                    'status' => in_array($row->status, ['pending', 'approved', 'rejected'], true) ? $row->status : 'pending',
                    'admin_remarks' => $row->admin_remarks,
                    'reviewed_by' => isset($row->reviewed_by) ? ($userIdMap['admin:'.$row->reviewed_by] ?? null) : null,
                    'reviewed_at' => $row->reviewed_at,
                    'created_at' => $row->created_at,
                    'updated_at' => $row->created_at,
                ]);
            }
        }

        DB::table('rooms')->orderBy('id')->chunk(100, function ($rooms): void {
            foreach ($rooms as $room) {
                $occupancy = DB::table('bookings')->where('room_id', $room->id)->whereIn('status', ['confirmed', 'checked_in'])->count();
                DB::table('rooms')->where('id', $room->id)->update([
                    'current_occupancy' => $occupancy,
                    'status' => $room->status === 'maintenance' ? 'maintenance' : ($occupancy >= $room->capacity ? 'full' : 'available'),
                ]);
            }
        });
    });

    $this->info('Legacy accounts, hostels, rooms, applications, bookings, payments, notifications and requests were imported.');
    $this->warn('Legacy SHA-256 password hashes are upgraded securely when each user signs in successfully.');
    return 0;
})->purpose('Import existing HostelHub MySQL records without deleting the source database');
