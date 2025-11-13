FROM nginx:stable-alpine
COPY nginx.conf /etc/nginx/nginx.conf
EXPOSE 80 443

version: '3.8'
services:
  web:
    build: .
    ports:
      - "3000:3000"
  nginx:
    build: ./nginx
    ports:
      - "80:80"
      - "443:443"
    depends_on:
      - web
  supabase:
    image: supabase/postgres:15
    environment:
      POSTGRES_PASSWORD: example
    ports:
      - "8000:8000"
