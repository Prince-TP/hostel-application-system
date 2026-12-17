<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\AccommodationApplication;
use App\Models\Booking;
use App\Models\Hostel;
use App\Models\HostelNotification;
use App\Models\Payment;
use App\Models\Room;
use App\Models\User;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;

class HostelApiController extends Controller
{
    private function success(mixed $data, string $message = 'Request completed.', int $status = 200): JsonResponse
    {
        return response()->json(['success' => true, 'message' => $message, 'data' => $data], $status);
    }

    public function createManager(Request $request): JsonResponse
    {
        $this->role($request, 'admin');
        $data = $request->validate([
            'name' => ['required', 'string', 'max:150'],
            'email' => ['required', 'email', 'max:150', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8'],
            'hostel_ids' => ['required', 'array', 'min:1'],
            'hostel_ids.*' => ['integer', 'distinct', 'exists:hostels,id'],
        ]);
        $hostelIds = $data['hostel_ids'];
        unset($data['hostel_ids']);
        $manager = User::create($data + ['role' => 'manager', 'status' => 'active']);
        $manager->managedHostels()->sync($hostelIds);

        return $this->success($manager->load('managedHostels:id,name'), 'Hostel manager created and assigned.', 201);
    }

    public function assignManager(Request $request, User $user): JsonResponse
    {
        $this->role($request, 'admin');
        abort_unless($user->role === 'manager', 404);
        $data = $request->validate([
            'hostel_ids' => ['required', 'array'],
            'hostel_ids.*' => ['integer', 'distinct', 'exists:hostels,id'],
        ]);
        $user->managedHostels()->sync($data['hostel_ids']);

        return $this->success($user->load('managedHostels:id,name'), 'Manager assignments updated.');
    }

    private function role(Request $request, string ...$roles): User
    {
        $user = $request->user();
        abort_unless($user && $user->hasRole(...$roles), 403, 'Your account does not have permission to do this.');

        return $user;
    }

    private function canManageHostel(User $user, Hostel $hostel): bool
    {
        return $user->hasRole('admin')
            || ($user->hasRole('manager') && $user->managedHostels()->whereKey($hostel->id)->exists());
    }

    private function assignedHostelIds(User $user): array
    {
        return $user->managedHostels()->pluck('hostels.id')->all();
    }

    private function synchronizeRoomOccupancy(Room $room): void
    {
        $occupancy = $room->bookings()->whereIn('status', ['confirmed', 'checked_in'])->count();
        $room->current_occupancy = $occupancy;
        if ($room->status !== 'maintenance') {
            $room->status = $occupancy >= $room->capacity ? 'full' : 'available';
        }
        $room->save();
    }

    private function notification(int $userId, string $title, string $message, string $type = 'info'): void
    {
        HostelNotification::create([
            'user_id' => $userId,
            'title' => $title,
            'message' => $message,
            'type' => $type,
            'created_at' => now(),
        ]);
    }

    public function register(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:150'],
            'email' => ['required', 'email', 'max:150', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
            'phone' => ['nullable', 'string', 'max:30'],
            'gender' => ['nullable', 'string', 'max:20'],
            'course' => ['nullable', 'string', 'max:150'],
            'department' => ['nullable', 'string', 'max:150'],
            'year_of_study' => ['nullable', 'integer', 'between:1,12'],
            'registration_number' => ['nullable', 'string', 'max:80', 'unique:users,registration_number'],
            'nationality' => ['nullable', 'string', 'max:100'],
        ]);
        $data['role'] = 'student';
        $data['status'] = 'active';
        $user = User::create($data);
        $token = $user->createToken('hostel-web', ['student'])->plainTextToken;
        $this->notification($user->id, 'Welcome to Smart Hostel', 'Your account is ready. Browse available rooms and submit an accommodation application.', 'success');

        return $this->success(['user' => $user, 'token' => $token], 'Account created successfully.', 201);
    }

    public function login(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);
        $user = User::where('email', strtolower(trim($data['email'])))->first();
        $isLegacyHash = $user && preg_match('/^[a-f0-9]{64}$/i', $user->password);
        $validPassword = $user && ($isLegacyHash
            ? hash_equals(strtolower($user->password), hash('sha256', $data['password']))
            : Hash::check($data['password'], $user->password));

        if ($user && $validPassword && $isLegacyHash) {
            // Upgrade the old application's SHA-256 hash after the first successful login.
            $user->password = $data['password'];
            $user->save();
        }

        if (!$user || !$validPassword) {
            return response()->json(['success' => false, 'message' => 'The email or password is incorrect.'], 401);
        }
        if ($user->status !== 'active') {
            return response()->json(['success' => false, 'message' => 'This account is suspended. Contact the hostel administrator.'], 403);
        }

        $user->forceFill(['last_login_at' => now()])->save();
        $token = $user->createToken('hostel-web', [$user->role])->plainTextToken;

        return $this->success(['user' => $user, 'token' => $token], 'Welcome back.');
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();

        return $this->success(null, 'You have been signed out.');
    }

    public function me(Request $request): JsonResponse
    {
        return $this->success($request->user()->load('managedHostels:id,name'));
    }

    public function updateProfile(Request $request): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:150'],
            'email' => ['sometimes', 'required', 'email', 'max:150', Rule::unique('users', 'email')->ignore($user->id)],
            'phone' => ['sometimes', 'nullable', 'string', 'max:30'],
            'gender' => ['sometimes', 'nullable', 'string', 'max:20'],
            'course' => ['sometimes', 'nullable', 'string', 'max:150'],
            'department' => ['sometimes', 'nullable', 'string', 'max:150'],
            'year_of_study' => ['sometimes', 'nullable', 'integer', 'between:1,12'],
            'registration_number' => ['sometimes', 'nullable', 'string', 'max:80', Rule::unique('users', 'registration_number')->ignore($user->id)],
            'date_of_birth' => ['sometimes', 'nullable', 'date'],
            'nationality' => ['sometimes', 'nullable', 'string', 'max:100'],
            'password' => ['sometimes', 'required', 'string', 'min:8', 'confirmed'],
        ]);
        if (isset($data['password'])) {
            $data['password'] = Hash::make($data['password']);
        }
        $user->update($data);

        return $this->success($user->fresh(), 'Profile updated.');
    }

    public function dashboard(Request $request): JsonResponse
    {
        $user = $request->user();
        if ($user->hasRole('student')) {
            return $this->success([
                'role' => 'student',
                'available_rooms' => Room::where('status', 'available')->whereColumn('current_occupancy', '<', 'capacity')->count(),
                'applications' => $user->applications()->with(['hostel:id,name', 'room:id,room_number,type,price_per_semester'])->latest()->get(),
                'bookings' => $user->bookings()->with(['room.hostel'])->latest()->get(),
                'payments' => $user->payments()->latest()->limit(8)->get(),
                'unread_notifications' => HostelNotification::where('user_id', $user->id)->where('is_read', false)->count(),
            ]);
        }

        $hostelIds = $user->hasRole('admin') ? null : $this->assignedHostelIds($user);
        $rooms = Room::query()->when($hostelIds !== null, fn (Builder $query) => $query->whereIn('hostel_id', $hostelIds));
        $applications = AccommodationApplication::query()->when($hostelIds !== null, fn (Builder $query) => $query->whereIn('hostel_id', $hostelIds));
        $payments = Payment::query()->when(
            $hostelIds !== null,
            fn (Builder $query) => $query->whereHas('booking.room', fn (Builder $rooms) => $rooms->whereIn('hostel_id', $hostelIds))
        );

        return $this->success([
            'role' => $user->role,
            'total_students' => User::where('role', 'student')->when(
                $hostelIds !== null,
                fn (Builder $query) => $query->whereHas('bookings.room', fn (Builder $rooms) => $rooms->whereIn('hostel_id', $hostelIds))
            )->count(),
            'total_hostels' => Hostel::when($hostelIds !== null, fn (Builder $query) => $query->whereIn('id', $hostelIds))->count(),
            'total_rooms' => (clone $rooms)->count(),
            'available_rooms' => (clone $rooms)->where('status', 'available')->whereColumn('current_occupancy', '<', 'capacity')->count(),
            'occupied_rooms' => (clone $rooms)->where('current_occupancy', '>', 0)->count(),
            'pending_applications' => (clone $applications)->where('status', 'pending')->count(),
            'approved_applications' => (clone $applications)->where('status', 'approved')->count(),
            'recent_applications' => (clone $applications)->with(['user:id,name,email', 'hostel:id,name', 'room:id,room_number'])->latest()->limit(8)->get(),
            'recent_payments' => $payments->with(['user:id,name', 'booking.room.hostel'])->latest()->limit(6)->get(),
        ]);
    }

    public function hostels(Request $request): JsonResponse
    {
        $user = $request->user();
        $query = Hostel::withCount(['rooms as available_rooms_count' => fn (Builder $rooms) => $rooms->where('status', 'available')->whereColumn('current_occupancy', '<', 'capacity')]);
        if (!$user || $user->hasRole('student')) {
            $query->where('status', 'active');
        } elseif ($user->hasRole('manager')) {
            $query->whereIn('id', $this->assignedHostelIds($user));
        }
        if ($request->filled('type')) {
            $query->where('type', $request->string('type'));
        }
        if ($request->filled('search')) {
            $search = '%'.$request->string('search').'%';
            $query->where(fn (Builder $builder) => $builder->where('name', 'like', $search)->orWhere('location', 'like', $search));
        }

        return $this->success($query->orderBy('name')->get());
    }

    public function showHostel(Request $request, Hostel $hostel): JsonResponse
    {
        $user = $request->user();
        abort_unless($hostel->status === 'active' || ($user && $this->canManageHostel($user, $hostel)), 404);
        abort_unless(!$user?->hasRole('manager') || $this->canManageHostel($user, $hostel), 403);

        return $this->success($hostel->load(['rooms' => fn ($query) => $query->orderBy('room_number')]));
    }

    public function store(Request $request): JsonResponse
    {
        $this->role($request, 'admin');
        $hostel = Hostel::create($this->validateHostel($request));

        return $this->success($hostel, 'Hostel created.', 201);
    }

    public function update(Request $request, Hostel $hostel): JsonResponse
    {
        abort_unless($this->canManageHostel($request->user(), $hostel), 403);
        $hostel->update($this->validateHostel($request, true));

        return $this->success($hostel->fresh(), 'Hostel updated.');
    }

    public function destroy(Request $request, Hostel $hostel): JsonResponse
    {
        $this->role($request, 'admin');
        abort_if(DB::table('applications')->where('hostel_id', $hostel->id)->exists(), 409, 'This hostel has application history and cannot be deleted.');
        abort_if($hostel->rooms()->whereHas('bookings')->exists(), 409, 'This hostel has booking history and cannot be deleted.');
        $hostel->delete();

        return $this->success(null, 'Hostel deleted.');
    }

    private function validateHostel(Request $request, bool $partial = false): array
    {
        $required = $partial ? ['sometimes', 'required'] : ['required'];

        return $request->validate([
            'name' => [...$required, 'string', 'max:150'],
            'type' => [...$required, Rule::in(['male', 'female', 'mixed'])],
            'location' => ['sometimes', 'nullable', 'string', 'max:200'],
            'description' => ['sometimes', 'nullable', 'string'],
            'warden_name' => ['sometimes', 'nullable', 'string', 'max:150'],
            'warden_phone' => ['sometimes', 'nullable', 'string', 'max:50'],
            'total_capacity' => ['sometimes', 'integer', 'min:0'],
            'amenities' => ['sometimes', 'nullable', 'array'],
            'amenities.*' => ['string', 'max:80'],
            'status' => ['sometimes', Rule::in(['active', 'inactive'])],
        ]);
    }

    public function rooms(Request $request): JsonResponse
    {
        $user = $request->user();
        $query = Room::with('hostel:id,name,type,location');
        if (!$user || $user->hasRole('student')) {
            $query->where('status', 'available')->whereColumn('current_occupancy', '<', 'capacity')
                ->whereHas('hostel', fn (Builder $hostels) => $hostels->where('status', 'active'));
        }
        if ($user?->hasRole('manager')) {
            $query->whereIn('hostel_id', $this->assignedHostelIds($user));
        }
        foreach (['hostel_id' => 'hostel_id', 'type' => 'type'] as $input => $column) {
            if ($request->filled($input)) {
                $query->where($column, $request->input($input));
            }
        }
        if ($request->filled('max_price')) {
            $query->where('price_per_semester', '<=', $request->float('max_price'));
        }
        if ($request->filled('search')) {
            $search = '%'.$request->string('search').'%';
            $query->where(fn (Builder $builder) => $builder->where('room_number', 'like', $search)->orWhereHas('hostel', fn (Builder $hostel) => $hostel->where('name', 'like', $search)));
        }

        return $this->success($query->orderBy('price_per_semester')->limit(100)->get());
    }

    public function showRoom(Request $request, Room $room): JsonResponse
    {
        $user = $request->user();
        if (!$user || $user->hasRole('student')) {
            abort_unless($room->status !== 'maintenance' && $room->hostel->status === 'active', 404);
        }
        if ($user?->hasRole('manager')) {
            abort_unless($this->canManageHostel($user, $room->hostel), 403);
        }

        return $this->success($room->load('hostel:id,name,type,location,warden_name,warden_phone'));
    }

    public function storeRoom(Request $request): JsonResponse
    {
        $this->role($request, 'admin');
        $data = $this->validateRoom($request);
        $room = Room::create($data);

        return $this->success($room->load('hostel'), 'Room created.', 201);
    }

    public function updateRoom(Request $request, Room $room): JsonResponse
    {
        abort_unless($this->canManageHostel($request->user(), $room->hostel), 403);
        $data = $this->validateRoom($request, true);
        if (isset($data['capacity'])) {
            abort_if($data['capacity'] < $room->current_occupancy, 422, 'Room capacity cannot be lower than its current occupancy.');
        }
        if ($request->user()->hasRole('manager')) {
            abort_unless($room->hostel_id === (int) ($data['hostel_id'] ?? $room->hostel_id), 403, 'Managers cannot move rooms to another hostel.');
        }
        $room->update($data);
        $this->synchronizeRoomOccupancy($room);

        return $this->success($room->fresh()->load('hostel'), 'Room updated.');
    }

    public function deleteRoom(Request $request, Room $room): JsonResponse
    {
        $this->role($request, 'admin');
        abort_if($room->bookings()->exists(), 409, 'This room has booking history and cannot be deleted.');
        $room->delete();

        return $this->success(null, 'Room deleted.');
    }

    private function validateRoom(Request $request, bool $partial = false): array
    {
        $required = $partial ? ['sometimes', 'required'] : ['required'];

        return $request->validate([
            'hostel_id' => [...$required, 'integer', 'exists:hostels,id'],
            'room_number' => [...$required, 'string', 'max:50'],
            'floor' => ['sometimes', 'nullable', 'string', 'max:20'],
            'type' => [...$required, Rule::in(['single', 'double', 'triple', 'quad', 'suite'])],
            'capacity' => [...$required, 'integer', 'between:1,20'],
            'price_per_semester' => [...$required, 'numeric', 'min:0'],
            'status' => ['sometimes', Rule::in(['available', 'full', 'maintenance'])],
            'amenities' => ['sometimes', 'nullable', 'array'],
            'amenities.*' => ['string', 'max:80'],
        ]);
    }

    public function applications(Request $request): JsonResponse
    {
        $user = $request->user();
        $query = AccommodationApplication::with(['user:id,name,email,registration_number,phone,gender', 'hostel:id,name', 'room:id,room_number,type,price_per_semester', 'reviewer:id,name']);
        if ($user->hasRole('student')) {
            $query->where('user_id', $user->id);
        } elseif ($user->hasRole('manager')) {
            $query->whereIn('hostel_id', $this->assignedHostelIds($user));
        } else {
            $this->role($request, 'admin');
        }
        if ($request->filled('status')) {
            $query->where('status', $request->string('status'));
        }

        return $this->success($query->latest()->limit(200)->get());
    }

    public function createApplication(Request $request): JsonResponse
    {
        $user = $this->role($request, 'student');
        $data = $request->validate([
            'hostel_id' => ['required', 'integer', 'exists:hostels,id'],
            'room_id' => ['nullable', 'integer', 'exists:rooms,id'],
            'academic_year' => ['required', 'string', 'max:20'],
            'semester' => ['required', 'string', 'max:20'],
            'reason' => ['nullable', 'string', 'max:3000'],
            'special_needs' => ['nullable', 'string', 'max:2000'],
            'emergency_contact' => ['nullable', 'string', 'max:150'],
            'emergency_phone' => ['nullable', 'string', 'max:50'],
        ]);
        $application = DB::transaction(function () use ($data, $user): AccommodationApplication {
            abort_if($user->applications()->whereIn('status', ['pending', 'approved'])->exists(), 409, 'You already have an active application.');
            $hostel = Hostel::where('status', 'active')->findOrFail($data['hostel_id']);
            if (!empty($data['room_id'])) {
                $room = Room::where('hostel_id', $hostel->id)->lockForUpdate()->findOrFail($data['room_id']);
                abort_unless($room->status === 'available' && $room->current_occupancy < $room->capacity, 422, 'The selected room is no longer available.');
            }

            return AccommodationApplication::create($data + ['user_id' => $user->id]);
        });
        $this->notification($user->id, 'Application received', 'Your accommodation application is now waiting for review.', 'info');

        return $this->success($application->load(['hostel', 'room']), 'Application submitted.', 201);
    }

    public function showApplication(Request $request, AccommodationApplication $application): JsonResponse
    {
        $this->assertApplicationAccess($request->user(), $application);

        return $this->success($application->load(['user:id,name,email', 'hostel', 'room', 'reviewer:id,name', 'booking']));
    }

    public function updateApplication(Request $request, AccommodationApplication $application): JsonResponse
    {
        abort_unless($request->user()->hasRole('student') && $application->user_id === $request->user()->id, 403);
        abort_unless($application->status === 'pending', 409, 'Only pending applications can be edited.');
        $application->update($request->validate([
            'reason' => ['sometimes', 'nullable', 'string', 'max:3000'],
            'special_needs' => ['sometimes', 'nullable', 'string', 'max:2000'],
            'emergency_contact' => ['sometimes', 'nullable', 'string', 'max:150'],
            'emergency_phone' => ['sometimes', 'nullable', 'string', 'max:50'],
        ]));

        return $this->success($application->fresh(), 'Application updated.');
    }

    public function deleteApplication(Request $request, AccommodationApplication $application): JsonResponse
    {
        abort_unless($request->user()->hasRole('admin') || ($application->user_id === $request->user()->id && $application->status === 'pending'), 403);
        $application->delete();

        return $this->success(null, 'Application deleted.');
    }

    private function assertApplicationAccess(User $user, AccommodationApplication $application): void
    {
        abort_unless(
            $user->hasRole('admin')
            || ($user->hasRole('student') && $application->user_id === $user->id)
            || ($user->hasRole('manager') && $user->managedHostels()->whereKey($application->hostel_id)->exists()),
            403
        );
    }

    public function decideApplication(Request $request, AccommodationApplication $application): JsonResponse
    {
        $admin = $this->role($request, 'admin');
        $data = $request->validate([
            'status' => ['required', Rule::in(['approved', 'rejected', 'waitlisted'])],
            'room_id' => ['nullable', 'integer', 'exists:rooms,id'],
            'admin_comments' => ['nullable', 'string', 'max:2000'],
        ]);

        DB::transaction(function () use ($application, $admin, $data): void {
            $application = AccommodationApplication::lockForUpdate()->findOrFail($application->id);
            abort_unless($application->status === 'pending' || $application->status === 'waitlisted', 409, 'This application has already been processed.');
            if ($data['status'] === 'approved') {
                $roomId = $data['room_id'] ?? $application->room_id;
                $room = $roomId
                    ? Room::where('hostel_id', $application->hostel_id)->lockForUpdate()->findOrFail($roomId)
                    : Room::where('hostel_id', $application->hostel_id)->where('status', 'available')->whereColumn('current_occupancy', '<', 'capacity')->lockForUpdate()->first();
                abort_unless($room, 422, 'There is no available room for this application.');
                abort_unless($room->status !== 'maintenance' && $room->current_occupancy < $room->capacity, 422, 'The selected room is full or under maintenance.');
                $booking = Booking::updateOrCreate(
                    ['application_id' => $application->id],
                    ['user_id' => $application->user_id, 'room_id' => $room->id, 'academic_year' => $application->academic_year, 'semester' => $application->semester, 'status' => 'confirmed']
                );
                $this->synchronizeRoomOccupancy($room);
                $application->room_id = $room->id;
                $this->notification($application->user_id, 'Application approved', 'Your application has been approved and room '.$room->room_number.' has been reserved.', 'success');
            } else {
                $booking = $application->booking;
                if ($booking && in_array($booking->status, ['confirmed', 'checked_in'], true)) {
                    $booking->status = 'cancelled';
                    $booking->save();
                    $this->synchronizeRoomOccupancy($booking->room);
                }
                $this->notification($application->user_id, 'Application update', 'Your application status is now '.$data['status'].'.', 'warning');
            }
            $application->status = $data['status'];
            $application->admin_comments = $data['admin_comments'] ?? null;
            $application->reviewed_by = $admin->id;
            $application->reviewed_at = now();
            $application->save();
        });

        return $this->success($application->fresh()->load(['user', 'hostel', 'room', 'booking']), 'Application decision saved.');
    }

    public function bookings(Request $request): JsonResponse
    {
        $user = $request->user();
        $query = Booking::with(['user:id,name,email', 'room.hostel', 'application:id,status']);
        if ($user->hasRole('student')) {
            $query->where('user_id', $user->id);
        } elseif ($user->hasRole('manager')) {
            $query->whereHas('room', fn (Builder $rooms) => $rooms->whereIn('hostel_id', $this->assignedHostelIds($user)));
        } else {
            $this->role($request, 'admin');
        }

        return $this->success($query->latest()->limit(200)->get());
    }

    public function showBooking(Request $request, Booking $booking): JsonResponse
    {
        $this->assertBookingAccess($request->user(), $booking);

        return $this->success($booking->load(['user:id,name,email', 'room.hostel', 'application']));
    }

    private function assertBookingAccess(User $user, Booking $booking): void
    {
        abort_unless(
            $user->hasRole('admin')
            || ($user->hasRole('student') && $booking->user_id === $user->id)
            || ($user->hasRole('manager') && $user->managedHostels()->whereKey($booking->room->hostel_id)->exists()),
            403
        );
    }

    public function createBooking(Request $request): JsonResponse
    {
        $this->role($request, 'admin');
        $data = $request->validate([
            'user_id' => ['required', 'integer', 'exists:users,id'],
            'room_id' => ['required', 'integer', 'exists:rooms,id'],
            'academic_year' => ['required', 'string', 'max:20'],
            'semester' => ['required', 'string', 'max:20'],
            'check_in_date' => ['nullable', 'date'],
            'check_out_date' => ['nullable', 'date', 'after_or_equal:check_in_date'],
        ]);
        $booking = DB::transaction(function () use ($data): Booking {
            $room = Room::lockForUpdate()->findOrFail($data['room_id']);
            abort_unless($room->status === 'available' && $room->current_occupancy < $room->capacity, 422, 'The selected room is not available.');
            $booking = Booking::create($data + ['status' => 'confirmed']);
            $this->synchronizeRoomOccupancy($room);

            return $booking;
        });

        return $this->success($booking->load(['user', 'room.hostel']), 'Booking created.', 201);
    }

    public function updateBooking(Request $request, Booking $booking): JsonResponse
    {
        $this->role($request, 'admin');
        $data = $request->validate([
            'room_id' => ['sometimes', 'integer', 'exists:rooms,id'],
            'check_in_date' => ['sometimes', 'nullable', 'date'],
            'check_out_date' => ['sometimes', 'nullable', 'date'],
            'status' => ['sometimes', Rule::in(['pending', 'confirmed', 'checked_in', 'completed', 'cancelled', 'vacated'])],
        ]);
        $oldRoom = $booking->room;
        DB::transaction(function () use ($booking, $data, $oldRoom): void {
            $newRoom = isset($data['room_id']) ? Room::lockForUpdate()->findOrFail($data['room_id']) : $oldRoom;
            $wasOccupying = in_array($booking->status, ['confirmed', 'checked_in'], true);
            $willOccupy = in_array($data['status'] ?? $booking->status, ['confirmed', 'checked_in'], true);
            $movingRooms = $newRoom->id !== $oldRoom->id;
            if ($willOccupy && (!$wasOccupying || $movingRooms)) {
                abort_unless($newRoom->status !== 'maintenance' && $newRoom->current_occupancy < $newRoom->capacity, 422, 'The new room has no available spaces.');
            }
            $booking->update($data);
            if ($booking->application_id) {
                AccommodationApplication::whereKey($booking->application_id)->update(['room_id' => $newRoom->id]);
            }
            $this->synchronizeRoomOccupancy($oldRoom);
            if ($newRoom->id !== $oldRoom->id) {
                $this->synchronizeRoomOccupancy($newRoom);
            }
        });

        return $this->success($booking->fresh()->load(['user', 'room.hostel']), 'Booking updated.');
    }

    public function deleteBooking(Request $request, Booking $booking): JsonResponse
    {
        $this->role($request, 'admin');
        $room = $booking->room;
        DB::transaction(function () use ($booking, $room): void {
            if ($booking->application_id) {
                AccommodationApplication::whereKey($booking->application_id)->update(['status' => 'cancelled']);
            }
            $booking->delete();
            $this->synchronizeRoomOccupancy($room);
        });

        return $this->success(null, 'Booking deleted.');
    }

    public function payments(Request $request): JsonResponse
    {
        $user = $request->user();
        $query = Payment::with(['user:id,name,email', 'booking.room.hostel', 'verifier:id,name']);
        if ($user->hasRole('student')) {
            $query->where('user_id', $user->id);
        } elseif ($user->hasRole('manager')) {
            $query->whereHas('booking.room', fn (Builder $rooms) => $rooms->whereIn('hostel_id', $this->assignedHostelIds($user)));
        } else {
            $this->role($request, 'admin');
        }

        return $this->success($query->latest()->limit(200)->get());
    }

    public function showPayment(Request $request, Payment $payment): JsonResponse
    {
        $this->assertPaymentAccess($request->user(), $payment);

        return $this->success($payment->load(['user', 'booking.room.hostel', 'verifier']));
    }

    private function assertPaymentAccess(User $user, Payment $payment): void
    {
        abort_unless(
            $user->hasRole('admin')
            || ($user->hasRole('student') && $payment->user_id === $user->id)
            || ($user->hasRole('manager') && $payment->booking && $user->managedHostels()->whereKey($payment->booking->room->hostel_id)->exists()),
            403
        );
    }

    public function createPayment(Request $request): JsonResponse
    {
        $user = $request->user();
        abort_unless($user->hasRole('student', 'admin'), 403);
        $data = $request->validate([
            'booking_id' => ['required', 'integer', 'exists:bookings,id'],
            'amount' => ['required', 'numeric', 'gt:0'],
            'payment_method' => ['required', 'string', 'max:50'],
            'transaction_ref' => ['required', 'string', 'max:100', 'unique:payments,transaction_ref'],
            'academic_year' => ['required', 'string', 'max:20'],
            'semester' => ['required', 'string', 'max:20'],
            'payment_date' => ['required', 'date'],
            'notes' => ['nullable', 'string', 'max:1000'],
        ]);
        $booking = Booking::findOrFail($data['booking_id']);
        abort_unless($user->hasRole('admin') || $booking->user_id === $user->id, 403);
        $payment = Payment::create($data + ['user_id' => $booking->user_id, 'status' => 'pending']);
        $this->notification($booking->user_id, 'Payment received', 'Your payment reference '.$payment->transaction_ref.' is waiting for verification.', 'info');

        return $this->success($payment, 'Payment recorded and awaiting verification.', 201);
    }

    public function updatePayment(Request $request, Payment $payment): JsonResponse
    {
        $admin = $this->role($request, 'admin');
        $data = $request->validate([
            'status' => ['sometimes', Rule::in(['pending', 'verified', 'rejected'])],
            'notes' => ['sometimes', 'nullable', 'string', 'max:1000'],
        ]);
        if (isset($data['status']) && in_array($data['status'], ['verified', 'rejected'], true)) {
            $data['verified_by'] = $admin->id;
            $data['verified_at'] = now();
        }
        $payment->update($data);
        if (isset($data['status'])) {
            $this->notification($payment->user_id, 'Payment status updated', 'Payment '.$payment->transaction_ref.' is '.$data['status'].'.', $data['status'] === 'verified' ? 'success' : 'warning');
        }

        return $this->success($payment->fresh(), 'Payment updated.');
    }

    public function deletePayment(Request $request, Payment $payment): JsonResponse
    {
        $this->role($request, 'admin');
        abort_unless($payment->status !== 'verified', 409, 'Verified payments cannot be deleted.');
        $payment->delete();

        return $this->success(null, 'Payment deleted.');
    }

    public function students(Request $request): JsonResponse
    {
        $this->role($request, 'admin');

        return $this->success(User::where('role', 'student')->withCount(['applications', 'bookings'])->orderBy('name')->limit(500)->get());
    }

    public function updateStudent(Request $request, User $user): JsonResponse
    {
        $this->role($request, 'admin');
        abort_unless($user->role === 'student', 404);
        $user->update($request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:150'],
            'phone' => ['sometimes', 'nullable', 'string', 'max:30'],
            'status' => ['sometimes', Rule::in(['active', 'suspended'])],
            'course' => ['sometimes', 'nullable', 'string', 'max:150'],
            'department' => ['sometimes', 'nullable', 'string', 'max:150'],
            'year_of_study' => ['sometimes', 'nullable', 'integer', 'between:1,12'],
        ]));

        return $this->success($user->fresh(), 'Student account updated.');
    }

    public function deleteStudent(Request $request, User $user): JsonResponse
    {
        $this->role($request, 'admin');
        abort_unless($user->role === 'student', 404);
        abort_if($user->bookings()->exists(), 409, 'A student with booking history cannot be deleted. Suspend the account instead.');
        $user->delete();

        return $this->success(null, 'Student account deleted.');
    }

    public function notifications(Request $request): JsonResponse
    {
        $user = $request->user();
        $query = HostelNotification::query()->where(function (Builder $builder) use ($user): void {
            $builder->where('user_id', $user->id)->orWhere('is_broadcast', true);
        });

        return $this->success($query->latest('created_at')->limit(100)->get());
    }

    public function createNotification(Request $request): JsonResponse
    {
        $admin = $this->role($request, 'admin');
        $data = $request->validate([
            'user_id' => ['nullable', 'integer', 'exists:users,id'],
            'title' => ['required', 'string', 'max:200'],
            'message' => ['required', 'string', 'max:5000'],
            'type' => ['sometimes', Rule::in(['info', 'success', 'warning', 'danger'])],
            'is_broadcast' => ['sometimes', 'boolean'],
            'action_url' => ['nullable', 'string', 'max:255'],
        ]);
        $broadcast = (bool) ($data['is_broadcast'] ?? false);
        abort_unless($broadcast || !empty($data['user_id']), 422, 'Select a student or enable broadcast delivery.');
        $notification = HostelNotification::create(array_replace($data, [
            'user_id' => $broadcast ? null : $data['user_id'],
            'admin_id' => $admin->id,
            'is_broadcast' => $broadcast,
            'created_at' => now(),
        ]));

        return $this->success($notification, 'Notification sent.', 201);
    }

    public function readNotification(Request $request, HostelNotification $notification): JsonResponse
    {
        abort_unless($notification->user_id === $request->user()->id || $notification->is_broadcast, 403);
        $notification->update(['is_read' => true, 'read_at' => now()]);

        return $this->success($notification, 'Notification marked as read.');
    }

    public function complaints(Request $request): JsonResponse
    {
        $user = $request->user();
        $query = DB::table('complaints')->join('hostels', 'hostels.id', '=', 'complaints.hostel_id')->select('complaints.*', 'hostels.name as hostel_name');
        if ($user->hasRole('student')) {
            $query->where('complaints.user_id', $user->id);
        } elseif ($user->hasRole('manager')) {
            $query->whereIn('complaints.hostel_id', $this->assignedHostelIds($user));
        } else {
            $this->role($request, 'admin');
        }

        return $this->success($query->orderByDesc('complaints.created_at')->limit(200)->get());
    }

    public function createComplaint(Request $request): JsonResponse
    {
        $user = $this->role($request, 'student');
        $data = $request->validate([
            'hostel_id' => ['required', 'exists:hostels,id'],
            'room_id' => ['nullable', 'exists:rooms,id'],
            'category' => ['required', 'string', 'max:50'],
            'title' => ['required', 'string', 'max:200'],
            'description' => ['required', 'string', 'max:5000'],
            'priority' => ['sometimes', Rule::in(['low', 'medium', 'high'])],
        ]);
        $id = DB::table('complaints')->insertGetId($data + ['user_id' => $user->id, 'status' => 'pending', 'created_at' => now(), 'updated_at' => now()]);

        return $this->success(DB::table('complaints')->find($id), 'Maintenance request submitted.', 201);
    }

    public function updateComplaint(Request $request, int $complaint): JsonResponse
    {
        $row = DB::table('complaints')->find($complaint);
        abort_unless($row, 404);
        $user = $request->user();
        if ($user->hasRole('student')) {
            abort_unless($row->user_id === $user->id && $row->status === 'pending', 403);
            $data = $request->validate(['title' => ['sometimes', 'required', 'string', 'max:200'], 'description' => ['sometimes', 'required', 'string', 'max:5000']]);
        } else {
            abort_unless($user->hasRole('admin') || ($user->hasRole('manager') && $user->managedHostels()->whereKey($row->hostel_id)->exists()), 403);
            $data = $request->validate([
                'status' => ['sometimes', Rule::in(['pending', 'in_progress', 'resolved', 'rejected'])],
                'admin_remarks' => ['sometimes', 'nullable', 'string', 'max:2000'],
            ]);
            if (($data['status'] ?? null) === 'resolved') {
                $data['resolved_by'] = $user->id;
                $data['resolved_at'] = now();
            }
        }
        DB::table('complaints')->where('id', $complaint)->update($data + ['updated_at' => now()]);

        return $this->success(DB::table('complaints')->find($complaint), 'Request updated.');
    }

    public function vacateRequests(Request $request): JsonResponse
    {
        $user = $request->user();
        $query = DB::table('vacate_requests')
            ->join('users', 'users.id', '=', 'vacate_requests.user_id')
            ->join('bookings', 'bookings.id', '=', 'vacate_requests.booking_id')
            ->join('rooms', 'rooms.id', '=', 'bookings.room_id')
            ->join('hostels', 'hostels.id', '=', 'rooms.hostel_id')
            ->select('vacate_requests.*', 'users.name as user_name', 'users.email as user_email', 'rooms.room_number', 'hostels.name as hostel_name');
        if ($user->hasRole('student')) {
            $query->where('vacate_requests.user_id', $user->id);
        } elseif ($user->hasRole('manager')) {
            $query->whereIn('vacate_requests.booking_id', Booking::whereHas('room', fn (Builder $rooms) => $rooms->whereIn('hostel_id', $this->assignedHostelIds($user)))->select('id'));
        } else {
            $this->role($request, 'admin');
        }

        return $this->success($query->orderByDesc('vacate_requests.created_at')->limit(200)->get());
    }

    public function createVacateRequest(Request $request): JsonResponse
    {
        $user = $this->role($request, 'student');
        $data = $request->validate([
            'booking_id' => ['required', 'integer', 'exists:bookings,id'],
            'vacate_date' => ['required', 'date'],
            'reason' => ['required', 'string', 'max:2000'],
        ]);
        $booking = Booking::findOrFail($data['booking_id']);
        abort_unless($booking->user_id === $user->id && in_array($booking->status, ['confirmed', 'checked_in'], true), 403);
        $id = DB::table('vacate_requests')->insertGetId($data + ['user_id' => $user->id, 'status' => 'pending', 'created_at' => now(), 'updated_at' => now()]);

        return $this->success(DB::table('vacate_requests')->find($id), 'Vacate request submitted.', 201);
    }

    public function updateVacateRequest(Request $request, int $vacateRequest): JsonResponse
    {
        $row = DB::table('vacate_requests')->find($vacateRequest);
        abort_unless($row, 404);
        $user = $request->user();
        abort_unless($user->hasRole('admin') || ($user->hasRole('manager') && $user->managedHostels()->whereKey(Booking::findOrFail($row->booking_id)->room->hostel_id)->exists()), 403);
        $data = $request->validate([
            'status' => ['required', Rule::in(['approved', 'rejected'])],
            'admin_remarks' => ['nullable', 'string', 'max:2000'],
        ]);
        DB::transaction(function () use ($data, $row, $user): void {
            DB::table('vacate_requests')->where('id', $row->id)->update($data + ['reviewed_by' => $user->id, 'reviewed_at' => now(), 'updated_at' => now()]);
            if ($data['status'] === 'approved') {
                $booking = Booking::with('room')->findOrFail($row->booking_id);
                $booking->status = 'vacated';
                $booking->save();
                if ($booking->application_id) {
                    AccommodationApplication::whereKey($booking->application_id)->update(['status' => 'cancelled']);
                }
                $this->synchronizeRoomOccupancy($booking->room);
            }
        });

        return $this->success(DB::table('vacate_requests')->find($vacateRequest), 'Vacate request reviewed.');
    }
}
