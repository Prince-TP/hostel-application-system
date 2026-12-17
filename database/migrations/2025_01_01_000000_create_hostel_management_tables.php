<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('users', function (Blueprint $table): void {
            $table->id();
            $table->string('name', 150);
            $table->string('email', 150)->unique();
            $table->timestamp('email_verified_at')->nullable();
            $table->string('password');
            $table->enum('role', ['student', 'admin', 'manager'])->default('student')->index();
            $table->enum('status', ['active', 'suspended'])->default('active')->index();
            $table->string('phone', 30)->nullable();
            $table->string('gender', 20)->nullable();
            $table->string('course', 150)->nullable();
            $table->string('department', 150)->nullable();
            $table->unsignedTinyInteger('year_of_study')->nullable();
            $table->string('registration_number', 80)->nullable()->unique();
            $table->date('date_of_birth')->nullable();
            $table->string('nationality', 100)->nullable();
            $table->timestamp('last_login_at')->nullable();
            $table->rememberToken();
            $table->timestamps();
        });

        Schema::create('personal_access_tokens', function (Blueprint $table): void {
            $table->id();
            $table->morphs('tokenable');
            $table->string('name');
            $table->string('token', 64)->unique();
            $table->text('abilities')->nullable();
            $table->timestamp('last_used_at')->nullable();
            $table->timestamp('expires_at')->nullable()->index();
            $table->timestamps();
        });

        Schema::create('hostels', function (Blueprint $table): void {
            $table->id();
            $table->string('name', 150);
            $table->enum('type', ['male', 'female', 'mixed']);
            $table->string('location', 200)->nullable();
            $table->text('description')->nullable();
            $table->string('warden_name', 150)->nullable();
            $table->string('warden_phone', 50)->nullable();
            $table->unsignedInteger('total_capacity')->default(0);
            $table->json('amenities')->nullable();
            $table->enum('status', ['active', 'inactive'])->default('active')->index();
            $table->timestamps();
        });

        Schema::create('hostel_managers', function (Blueprint $table): void {
            $table->foreignId('hostel_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->primary(['hostel_id', 'user_id']);
            $table->timestamps();
        });

        Schema::create('rooms', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('hostel_id')->constrained()->cascadeOnDelete();
            $table->string('room_number', 50);
            $table->string('floor', 20)->nullable();
            $table->enum('type', ['single', 'double', 'triple', 'quad', 'suite']);
            $table->unsignedTinyInteger('capacity')->default(1);
            $table->unsignedTinyInteger('current_occupancy')->default(0);
            $table->decimal('price_per_semester', 10, 2)->default(0);
            $table->enum('status', ['available', 'full', 'maintenance'])->default('available')->index();
            $table->json('amenities')->nullable();
            $table->timestamps();
            $table->unique(['hostel_id', 'room_number']);
            $table->index(['hostel_id', 'status']);
        });

        Schema::create('applications', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('hostel_id')->constrained()->cascadeOnDelete();
            $table->foreignId('room_id')->nullable()->constrained()->nullOnDelete();
            $table->string('academic_year', 20);
            $table->string('semester', 20)->default('1');
            $table->text('reason')->nullable();
            $table->text('special_needs')->nullable();
            $table->string('emergency_contact', 150)->nullable();
            $table->string('emergency_phone', 50)->nullable();
            $table->enum('status', ['pending', 'approved', 'rejected', 'waitlisted', 'cancelled'])->default('pending')->index();
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('reviewed_at')->nullable();
            $table->text('admin_comments')->nullable();
            $table->timestamps();
            $table->index(['user_id', 'status']);
        });

        Schema::create('bookings', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('application_id')->nullable()->unique()->constrained('applications')->nullOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('room_id')->constrained()->restrictOnDelete();
            $table->string('academic_year', 20);
            $table->string('semester', 20)->default('1');
            $table->date('check_in_date')->nullable();
            $table->date('check_out_date')->nullable();
            $table->enum('status', ['pending', 'confirmed', 'checked_in', 'completed', 'cancelled', 'vacated'])->default('confirmed')->index();
            $table->timestamps();
            $table->index(['user_id', 'status']);
            $table->index(['room_id', 'status']);
        });

        Schema::create('payments', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('booking_id')->nullable()->constrained()->nullOnDelete();
            $table->decimal('amount', 10, 2);
            $table->string('payment_method', 50);
            $table->string('transaction_ref', 100)->unique();
            $table->string('academic_year', 20);
            $table->string('semester', 20)->default('1');
            $table->date('payment_date');
            $table->enum('status', ['pending', 'verified', 'rejected'])->default('pending')->index();
            $table->text('notes')->nullable();
            $table->foreignId('verified_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('verified_at')->nullable();
            $table->timestamps();
            $table->index(['user_id', 'status']);
        });

        Schema::create('notifications', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->cascadeOnDelete();
            $table->foreignId('admin_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('title', 200);
            $table->text('message');
            $table->string('type', 20)->default('info');
            $table->boolean('is_read')->default(false);
            $table->boolean('is_broadcast')->default(false);
            $table->string('action_url', 255)->nullable();
            $table->timestamp('created_at')->useCurrent();
            $table->timestamp('read_at')->nullable();
            $table->index(['user_id', 'is_read']);
        });

        Schema::create('complaints', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('hostel_id')->constrained()->cascadeOnDelete();
            $table->foreignId('room_id')->nullable()->constrained()->nullOnDelete();
            $table->string('category', 50);
            $table->string('title', 200);
            $table->text('description');
            $table->enum('priority', ['low', 'medium', 'high'])->default('medium');
            $table->enum('status', ['pending', 'in_progress', 'resolved', 'rejected'])->default('pending')->index();
            $table->text('admin_remarks')->nullable();
            $table->foreignId('resolved_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('resolved_at')->nullable();
            $table->timestamps();
        });

        Schema::create('vacate_requests', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('booking_id')->constrained()->cascadeOnDelete();
            $table->date('vacate_date');
            $table->text('reason');
            $table->enum('status', ['pending', 'approved', 'rejected'])->default('pending')->index();
            $table->text('admin_remarks')->nullable();
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('reviewed_at')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('vacate_requests');
        Schema::dropIfExists('complaints');
        Schema::dropIfExists('notifications');
        Schema::dropIfExists('payments');
        Schema::dropIfExists('bookings');
        Schema::dropIfExists('applications');
        Schema::dropIfExists('rooms');
        Schema::dropIfExists('hostel_managers');
        Schema::dropIfExists('hostels');
        Schema::dropIfExists('personal_access_tokens');
        Schema::dropIfExists('users');
    }
};
