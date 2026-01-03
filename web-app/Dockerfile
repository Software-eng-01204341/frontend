FROM node:20

WORKDIR /app

COPY package*.json ./

RUN npm install

ENV PORT = 5173

EXPOSE 5173

CMD ["npm", "run", "dev","--","--host"]