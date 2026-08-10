# app/controllers/v1/academy_registrations_controller.rb
require "net/http"
require "uri"
require "json"

class V1::AcademyRegistrationsController < ApplicationController
  def create
    recaptcha_token = params[:recaptcha_token]

    # 1. Validar el token de reCAPTCHA
    unless verify_recaptcha(recaptcha_token)
      return render json: { status: "error", message: "reCAPTCHA falló (posible bot)" }, status: :unauthorized
    end

    # 2. Guardar los datos en la base de datos
    registration = AcademyRegistration.create!(registration_params)

    # 3. Disparar los correos
    AcademyMailer.new_registration_email(registration).deliver_now!
    AcademyMailer.welcome_email(registration).deliver_now!

    # 4. Responder al frontend
    render json: { status: "ok", message: "Registro procesado correctamente" }

  rescue ActiveRecord::RecordInvalid => e
    # Captura errores de validación del modelo (ej: email vacío)
    render json: { status: "error", message: "Datos inválidos: #{e.record.errors.full_messages.join(', ')}" }, status: :unprocessable_entity
  rescue => e
    # Captura cualquier otro error general
    render json: { status: "error", message: e.message }, status: :unprocessable_entity
  end

  private

  # Strong Parameters: Define explícitamente qué campos permitimos guardar
  def registration_params
    params.permit(:full_name, :email, :phone, :has_cdl, :driving_experience)
  end

  # Validación de reCAPTCHA aislada en este controlador
  def verify_recaptcha(token)
    secret_key = ENV["RECAPTCHA_SECRET_KEY"]

    uri = URI.parse("https://www.google.com/recaptcha/api/siteverify")
    response = Net::HTTP.post_form(uri, {
      "secret" => secret_key,
      "response" => token
    })

    result = JSON.parse(response.body)

    # score recomendado: >= 0.5
    result["success"] && result["score"].to_f >= 0.5
  end
end
